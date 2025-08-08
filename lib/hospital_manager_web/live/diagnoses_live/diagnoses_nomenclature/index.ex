defmodule HospitalManagerWeb.DiagnosesLive.DiagnosesNomenclature.Index do
  use HospitalManagerWeb, :live_view
  import Ecto.Query, warn: false
  import HospitalManagerWeb.CoreComponents
  import HospitalManager.Utils.LiveViewHelpers

  alias HospitalManager.DiagnosesNomenclature
  alias HospitalManager.ImportHandler
  alias HospitalManager.Nomenclatures.Diagnosis
  alias HospitalManager.Utils.BreadcrumbHelper
  alias HospitalManager.Workers.DiagnosesImportWorker
  alias HospitalManagerWeb.Live.Components.ModalFormComponent

  @moduledoc """
  LiveView for managing the Diagnoses nomenclature in the Hospital Manager backoffice.

  This module provides a robust, user-friendly CRUD and XML import interface for diagnoses, matching the features and UI/UX of other nomenclature systems. It leverages Phoenix LiveView for real-time updates, dynamic filtering, sorting, and pagination, and integrates with Oban for background XML import jobs.

  Features:
  - List, filter, sort, and paginate diagnoses in a data grid
  - Add, edit, and delete diagnoses using a generic modal form component
  - Import diagnoses from XML files with progress feedback and error handling
  - Real-time, multi-field filtering and dynamic filter bar
  - Consistent, modern UI/UX with i18n support via Gettext
  - Handles background import status updates via PubSub
  """

  @per_page 15
  @upload_ref :diagnoses_xml_upload
  # 500 MB
  @max_file_size_bytes 500 * 1_024 * 1_024
  @pubsub_topic "oban_import_status_diagnoses"

  @impl true
  def mount(params, _session, socket) do
    current_user = Map.get(socket.assigns, :current_user)
    socket = ImportHandler.subscribe_pubsub(socket, @pubsub_topic)

    filters = [
      %{label: gettext("Code"), field: :search_code, placeholder: gettext("Code...")},
      %{label: gettext("Name"), field: :search_name, placeholder: gettext("Name...")}
    ]

    initial_filters = %{
      "search_code" => "",
      "search_name" => "",
      "search_inserted_by" => "",
      "search_updated_by" => ""
    }

    search_form = to_form(initial_filters, as: :filters)

    socket =
      socket
      |> BreadcrumbHelper.assign_breadcrumbs(__MODULE__, :index, params)
      |> assign(:current_user, current_user)
      |> assign(:page_number, 1)
      |> assign(:filters, initial_filters)
      |> assign(:sort_by, :code)
      |> assign(:sort_direction, :asc)
      |> assign(:import_modal, false)
      |> assign(:import_processing, false)
      |> assign(:background_import_active, false)
      |> assign(:upload_ref, @upload_ref)
      |> assign(:current_path, ~p"/backoffice/nomenclature/diagnoses")
      |> assign(:query_params, %{})
      |> assign(:filters_config, filters)
      |> assign(:search_form, search_form)
      |> assign(:on_clear_path, ~p"/backoffice/nomenclature/diagnoses")
      |> assign(:on_clear_event, "clear_search")
      |> assign(:modal_action, nil)
      |> assign(:modal_diagnosis, nil)
      |> assign(:modal_changeset, nil)
      |> allow_upload(@upload_ref,
        accept: ~w(.xml),
        max_entries: 1,
        auto_upload: false,
        max_file_size: @max_file_size_bytes
      )
      |> assign(:actions, [])
      |> assign(:show_row_number, false)
      |> assign(:row_id, fn _ -> nil end)
      |> load_page()

    {:ok, socket}
  end

  @impl true
  def handle_event("show_import_modal", _params, socket) do
    {:noreply, assign(socket, import_modal: true)}
  end

  @impl true
  def handle_event("hide_import_modal", _params, socket) do
    upload_ref = socket.assigns.upload_ref

    socket_after_cancel =
      case socket.assigns.uploads[upload_ref] do
        %{entries: [entry | _]} -> cancel_upload(socket, upload_ref, entry.ref)
        _ -> socket
      end

    {:noreply, assign(socket_after_cancel, import_modal: false, import_processing: false)}
  end

  @impl true
  def handle_event("upload_xml", _params, socket) do
    upload_ref = socket.assigns.upload_ref

    if socket.assigns.import_processing || socket.assigns.background_import_active do
      {:noreply, socket}
    else
      case Phoenix.LiveView.uploaded_entries(socket, upload_ref) do
        {[], _in_progress} ->
          {:noreply, assign(socket, :import_processing, false)}

        {[entry | _], _in_progress} ->
          {:ok, updated_socket} =
            ImportHandler.handle_upload_and_enqueue(
              assign(socket, :import_processing, true),
              entry,
              worker: DiagnosesImportWorker,
              pubsub_topic: @pubsub_topic,
              resource_label: gettext("diagnoses")
            )

          {:noreply, updated_socket}
      end
    end
  end

  @impl true
  def handle_event("validate_upload", _params, socket) do
    {:noreply, socket}
  end

  @impl true
  def handle_event("search", %{"filters" => filters}, socket) do
    search_params = %{
      "page" => "1",
      "search_code" => Map.get(filters, "search_code", ""),
      "search_name" => Map.get(filters, "search_name", ""),
      "search_inserted_by" => Map.get(filters, "search_inserted_by", ""),
      "search_updated_by" => Map.get(filters, "search_updated_by", "")
    }

    search_params =
      Map.merge(search_params, %{
        "sort_by" => Atom.to_string(socket.assigns.sort_by),
        "sort_direction" => if(socket.assigns.sort_direction == :asc, do: "asc", else: "desc")
      })

    path = ~p"/backoffice/nomenclature/diagnoses?#{search_params}"

    {:noreply, push_patch(socket, to: path)}
  end

  @impl true
  def handle_event("search", params, socket) do
    filters = extract_search_filters(params)

    search_params =
      filters
      |> Map.put("page", "1")
      |> Map.put("sort_by", Atom.to_string(socket.assigns.sort_by))
      |> Map.put(
        "sort_direction",
        if(socket.assigns.sort_direction == :asc, do: "asc", else: "desc")
      )

    path = ~p"/backoffice/nomenclature/diagnoses?#{search_params}"

    {:noreply, push_patch(socket, to: path)}
  end

  @impl true
  def handle_event("clear_search", _params, socket) do
    initial_filters = %{
      "search_code" => "",
      "search_name" => "",
      "search_inserted_by" => "",
      "search_updated_by" => ""
    }

    search_form = to_form(initial_filters, as: :filters)

    socket =
      socket
      |> assign(:filters, initial_filters)
      |> assign(:page_number, 1)
      |> assign(:search_form, search_form)
      |> load_page()

    {:noreply, socket}
  end

  @impl true
  def handle_event("sort", %{"field" => field}, socket) do
    field_atom = String.to_existing_atom(field)

    sort_direction =
      if socket.assigns.sort_by == field_atom do
        if socket.assigns.sort_direction == :asc, do: :desc, else: :asc
      else
        :asc
      end

    sort_params = %{
      "page" => Integer.to_string(socket.assigns.page_number),
      "sort_by" => Atom.to_string(field_atom),
      "sort_direction" => if(sort_direction == :asc, do: "asc", else: "desc")
    }

    filters = socket.assigns.filters

    sort_params =
      Map.merge(sort_params, %{
        "search_code" => filters["search_code"] || "",
        "search_name" => filters["search_name"] || "",
        "search_inserted_by" => filters["search_inserted_by"] || "",
        "search_updated_by" => filters["search_updated_by"] || ""
      })

    path = ~p"/backoffice/nomenclature/diagnoses?#{sort_params}"

    {:noreply, push_patch(socket, to: path)}
  end

  @impl true
  def handle_event("paginate", %{"page" => page}, socket) do
    page_params = %{
      "page" => page,
      "sort_by" => Atom.to_string(socket.assigns.sort_by),
      "sort_direction" => if(socket.assigns.sort_direction == :asc, do: "asc", else: "desc")
    }

    filters = socket.assigns.filters

    page_params =
      Map.merge(page_params, %{
        "search_code" => filters["search_code"] || "",
        "search_name" => filters["search_name"] || "",
        "search_inserted_by" => filters["search_inserted_by"] || "",
        "search_updated_by" => filters["search_updated_by"] || ""
      })

    path = ~p"/backoffice/nomenclature/diagnoses?#{page_params}"

    {:noreply, push_patch(socket, to: path)}
  end

  @impl true
  def handle_event("save_diagnosis", %{"diagnosis" => params}, socket) do
    %{modal_action: action, modal_diagnosis: diagnosis, current_user: current_user} =
      socket.assigns

    save_diagnosis(socket, action, diagnosis, params, current_user)
  end

  @impl true
  def handle_event("cancel_upload", %{"ref" => ref}, socket) do
    upload_ref = socket.assigns.upload_ref
    {:noreply, cancel_upload(socket, upload_ref, ref)}
  end

  @impl true
  def handle_params(params, _url, socket) do
    socket =
      BreadcrumbHelper.assign_breadcrumbs(
        socket,
        __MODULE__,
        socket.assigns.live_action,
        params
      )

    page_number = Map.get(params, "page", "1") |> String.to_integer()
    sort_by = Map.get(params, "sort_by", "code") |> String.to_atom()
    sort_direction = if Map.get(params, "sort_direction") == "desc", do: :desc, else: :asc

    filters = extract_filters(params)
    search_form = to_form(filters, as: :filters)
    query_params = build_query_params(filters, sort_by, sort_direction)

    {modal_action, modal_diagnosis, modal_changeset} =
      determine_modal_state(params, socket.assigns.current_user)

    socket =
      socket
      |> assign(:page_number, page_number)
      |> assign(:sort_by, sort_by)
      |> assign(:sort_direction, sort_direction)
      |> assign(:filters, filters)
      |> assign(:search_form, search_form)
      |> assign(:query_params, query_params)
      |> assign(:modal_action, modal_action)
      |> assign(:modal_diagnosis, modal_diagnosis)
      |> assign(:modal_changeset, modal_changeset)
      |> load_page()

    socket = handle_invalid_id_redirect(socket, params, page_number)

    {:noreply, socket}
  end

  @impl true
  def handle_info({:import_setup_error, message}, socket) do
    {:noreply,
     socket
     |> put_flash(:error, message)
     |> assign(:import_processing, false)
     |> assign(:background_import_active, false)}
  end

  @impl true
  def handle_info({:prepare_oban_job_with_copied_file, file_path, original_filename}, socket) do
    case ImportHandler.enqueue_oban_job(
           socket,
           file_path,
           original_filename,
           worker: DiagnosesImportWorker,
           pubsub_topic: @pubsub_topic,
           resource_label: gettext("diagnoses")
         ) do
      {:ok, _job} ->
        socket =
          socket
          |> put_flash(
            :info,
            gettext("XML import for '%{filename}' started. Please wait...",
              filename: original_filename
            )
          )
          |> assign(:background_import_active, true)
          |> assign(:import_modal, false)
          |> assign(:import_processing, false)

        {:noreply, socket}

      {:error, changeset_or_error} ->
        error_message =
          case changeset_or_error do
            %Ecto.Changeset{} ->
              "Invalid XML format: #{inspect(changeset_or_error.errors)}"

            error ->
              "Error starting import: #{inspect(error)}"
          end

        {:noreply,
         socket
         |> put_flash(:error, error_message)
         |> assign(:import_processing, false)
         |> assign(:background_import_active, false)}
    end
  end

  @impl true
  def handle_info({:import_file_copy_error, error_message, _filename}, socket) do
    {:noreply,
     socket
     |> put_flash(:error, error_message)
     |> assign(:import_processing, false)
     |> assign(:background_import_active, false)}
  end

  @impl true
  def handle_info(
        %Phoenix.Socket.Broadcast{
          topic: @pubsub_topic,
          event: "import_status",
          payload: payload
        },
        socket
      ) do
    {:noreply,
     ImportHandler.handle_pubsub_broadcast(
       %{payload: payload},
       socket,
       load_page_fun: fn socket -> load_page(socket) end
     )}
  end

  @impl true
  def handle_info(
        %Phoenix.Socket.Broadcast{
          topic: @pubsub_topic,
          event: "import_finished",
          payload: payload
        },
        socket
      ) do
    result =
      try do
        socket
        |> assign(:background_import_active, false)
        |> put_flash(
          (payload.status == :ok && :info) || (payload.status == :warning && :warning) || :error,
          payload.message
        )
        |> load_page()
      rescue
        e ->
          require Logger

          Logger.error(
            "Error handling import_finished message: #{inspect(e)}, #{inspect(payload)}"
          )

          socket |> assign(:background_import_active, false)
      end

    {:noreply, result}
  end

  @impl true
  def handle_info(
        {HospitalManagerWeb.Live.Components.ModalFormComponent, {:saved, item}},
        socket
      ) do
    flash_message =
      if Map.has_key?(item, :__meta__) && item.__meta__.state == :loaded,
        do: gettext("Diagnosis updated successfully."),
        else: gettext("Diagnosis created successfully.")

    socket =
      socket
      |> put_flash(:info, flash_message)
      |> push_patch(to: ~p"/backoffice/nomenclature/diagnoses?#{socket.assigns.query_params}")

    {:noreply, socket}
  end

  defp load_page(socket) do
    %{
      page_number: page_number,
      sort_by: sort_by,
      sort_direction: sort_direction,
      filters: filters
    } = socket.assigns

    params =
      filters
      |> Map.put("page", page_number)
      |> Map.put("page_size", @per_page)
      |> Map.put("sort_by", Atom.to_string(sort_by))
      |> Map.put("sort_direction", Atom.to_string(sort_direction))

    page = DiagnosesNomenclature.list_diagnoses(params)

    search_form = to_form(filters, as: :filters)

    columns = [
      %{
        header: gettext("Code"),
        field: :code,
        component: &code_cell/1
      },
      %{
        header: gettext("Name"),
        field: :name,
        component: &text_cell/1,
        key: :name,
        td_class: "px-2 py-1.5 max-w-xs"
      },
      %{
        header: gettext("Entity Level"),
        field: :entity_level,
        component: &integer_cell/1,
        key: :entity_level
      },
      %{
        header: gettext("Parent Code"),
        field: :parent_code,
        component: &simple_text_cell/1,
        key: :parent_code
      }
    ]

    query_params = %{
      "search_code" => filters["search_code"],
      "search_name" => filters["search_name"],
      "search_inserted_by" => filters["search_inserted_by"],
      "search_updated_by" => filters["search_updated_by"],
      "sort_by" => Atom.to_string(sort_by),
      "sort_direction" => Atom.to_string(sort_direction),
      "page" => page_number
    }

    actions = [
      %{
        component: fn assigns ->
          encrypted_id = encrypt_id(assigns.row.id)
          edit_params = Map.merge(query_params, %{"action" => "edit", "id" => encrypted_id})
          edit_path = ~p"/backoffice/nomenclature/diagnoses?#{edit_params}"

          assigns = assign(assigns, :edit_path, edit_path)

          ~H"""
          <.link patch={@edit_path} class="text-blue-600 hover:text-blue-800" title={gettext("Edit")}>
            <.icon name="hero-pencil-solid" class="w-4 h-4" />
          </.link>
          """
        end
      }
    ]

    socket
    |> assign(:page, page)
    |> assign(:rows, page.entries)
    |> assign(:query_params, query_params)
    |> assign(:columns, columns)
    |> assign(:actions, actions)
    |> assign(:page_title, gettext("Diagnoses Nomenclature"))
    |> assign(:search_form, search_form)
  end

  defp save_diagnosis(socket, :new, _diagnosis, params, current_user) do
    case DiagnosesNomenclature.create_diagnosis(params, current_user) do
      {:ok, _diagnosis} ->
        socket =
          socket
          |> put_flash(:info, gettext("Diagnosis created successfully"))
          |> push_patch(to: ~p"/backoffice/nomenclature/diagnoses?#{socket.assigns.query_params}")

        {:noreply, socket}

      {:error, changeset} ->
        {:noreply,
         socket
         |> assign(:modal_changeset, changeset)
         |> put_flash(:error, gettext("Error creating diagnosis"))}
    end
  end

  defp save_diagnosis(socket, :edit, diagnosis, params, current_user) do
    case DiagnosesNomenclature.update_diagnosis(diagnosis, params, current_user) do
      {:ok, _diagnosis} ->
        socket =
          socket
          |> put_flash(:info, gettext("Diagnosis updated successfully"))
          |> push_patch(to: ~p"/backoffice/nomenclature/diagnoses?#{socket.assigns.query_params}")

        {:noreply, socket}

      {:error, changeset} ->
        {:noreply,
         socket
         |> assign(:modal_changeset, changeset)
         |> put_flash(:error, gettext("Error updating diagnosis"))}
    end
  end

  defp code_cell(assigns) do
    ~H"""
    <div class="font-mono text-sm">
      {@row.code}
    </div>
    """
  end

  defp text_cell(assigns) do
    ~H"""
    <div class="text-sm truncate max-w-xs" title={Map.get(@row, @key)}>
      {Map.get(@row, @key)}
    </div>
    """
  end

  defp simple_text_cell(assigns) do
    ~H"""
    <div class="text-sm">
      {Map.get(@row, @key)}
    </div>
    """
  end

  defp integer_cell(assigns) do
    ~H"""
    <div class="text-sm text-center">
      {Map.get(@row, @key)}
    </div>
    """
  end

  defp extract_filters(params) do
    %{
      "search_code" => Map.get(params, "search_code", ""),
      "search_name" => Map.get(params, "search_name", ""),
      "search_inserted_by" => Map.get(params, "search_inserted_by", ""),
      "search_updated_by" => Map.get(params, "search_updated_by", "")
    }
  end

  defp extract_search_filters(params) do
    top_level_params = params
    nested_params = Map.get(params, "filters", %{})

    for key <- ["search_code", "search_name", "search_inserted_by", "search_updated_by"],
        into: %{} do
      value = Map.get(top_level_params, key) || Map.get(nested_params, key) || ""
      {key, value}
    end
  end

  defp build_query_params(filters, sort_by, sort_direction) do
    %{
      "search_code" => filters["search_code"],
      "search_name" => filters["search_name"],
      "search_inserted_by" => filters["search_inserted_by"],
      "search_updated_by" => filters["search_updated_by"],
      "sort_by" => Atom.to_string(sort_by),
      "sort_direction" => Atom.to_string(sort_direction)
    }
  end

  defp determine_modal_state(%{"action" => "edit", "id" => encrypted_id}, current_user) do
    with {:ok, id} <- decrypt_id(encrypted_id),
         diagnosis <- DiagnosesNomenclature.get_diagnosis!(id),
         changeset <- DiagnosesNomenclature.change_diagnosis(diagnosis, %{}, current_user) do
      {:edit, diagnosis, changeset}
    else
      {:error, :invalid} ->
        {nil, nil, nil}
    end
  end

  defp determine_modal_state(%{"action" => "new"}, current_user) do
    changeset = DiagnosesNomenclature.change_diagnosis(%Diagnosis{}, %{}, current_user)
    {:new, %Diagnosis{}, changeset}
  end

  defp determine_modal_state(_params, _current_user) do
    {nil, nil, nil}
  end

  defp handle_invalid_id_redirect(
         %{assigns: %{modal_action: nil}} = socket,
         %{"action" => "edit", "id" => _},
         page_number
       ) do
    socket
    |> put_flash(:error, gettext("Something went wrong. Please try again."))
    |> push_patch(to: ~p"/backoffice/nomenclature/diagnoses?page=#{page_number}")
  end

  defp handle_invalid_id_redirect(socket, _params, _page_number), do: socket
end
