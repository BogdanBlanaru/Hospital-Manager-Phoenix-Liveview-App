defmodule HospitalManagerWeb.DrugsLive.DrugsNomenclature.Index do
  use HospitalManagerWeb, :live_view
  import Ecto.Query, warn: false
  import HospitalManager.Utils.LiveViewHelpers

  alias HospitalManager.DrugsNomenclature
  alias HospitalManager.ImportHandler
  alias HospitalManager.Nomenclatures.Drug
  alias HospitalManager.Utils.BreadcrumbHelper
  alias HospitalManager.Workers.DrugsImportWorker
  alias Phoenix.HTML.FormData

  @default_page_size 15
  @upload_ref :drugs_xml_upload
  @max_file_size_bytes 100 * 1_024 * 1_024
  @pubsub_topic "oban_import_status_drugs"

  @moduledoc """
  This LiveView module is responsible for rendering and managing the main interface for the drug nomenclature.

  It provides a comprehensive set of features for interacting with the drug catalog, including:

  - **Displaying Data**: Renders a paginated, sortable, and filterable table of all drugs in the system.
  - **Search and Filtering**: Allows users to search for drugs by code, name, active substance, and ATC code.
  - **CRUD Operations**: Serves as the entry point for editing drug records, which are handled by a modal form component.
  - **Asynchronous XML Import**: Manages the upload of a drug catalog via an XML file. The file is processed in the background using an `Oban` worker (`DrugsImportWorker`) to ensure the UI remains responsive.
  - **Real-time Updates**: Subscribes to a PubSub topic (`oban_import_status`) to receive live updates on the status of the background import job, providing feedback to the user upon completion or failure.
  """

  @impl true
  def mount(params, session, socket) do
    socket = ImportHandler.subscribe_pubsub(socket, @pubsub_topic)

    {sort_by, sort_direction} = get_sort_params(params)

    initial_search_params = extract_search_params_from_url(params)
    page = get_page_param(params)

    query_params =
      Map.merge(
        initial_search_params,
        %{
          "sort_by" => Atom.to_string(sort_by),
          "sort_direction" => Atom.to_string(sort_direction)
        }
      )

    columns = [
      %{header: gettext("Code"), component: &code_cell/1, field: :code},
      %{
        header: gettext("Commercial Name"),
        component: &text_cell/1,
        key: :name,
        td_class: "px-2 py-1.5 max-w-xs",
        field: :name
      },
      %{
        header: gettext("Active Substance"),
        component: &text_cell/1,
        key: :active_substance,
        td_class: "px-2 py-1.5 max-w-xs",
        field: :active_substance
      },
      %{
        header: gettext("Concentration"),
        component: &simple_text_cell/1,
        key: :concentration,
        field: :concentration
      },
      %{
        header: gettext("Pharmaceutical Form"),
        component: &text_cell/1,
        key: :pharmaceutical_form,
        td_class: "px-2 py-1.5 max-w-xs",
        field: :pharmaceutical_form
      },
      %{header: "ATC Code", component: &simple_text_cell/1, key: :atc_code, field: :atc_code},
      %{
        header: gettext("Company"),
        component: &text_cell/1,
        key: :company,
        td_class: "px-2 py-1.5 max-w-xs",
        field: :company
      },
      %{header: gettext("Valid From"), component: &date_cell/1, field: :valid_from}
    ]

    filters = [
      %{label: gettext("Code"), field: :search_code, placeholder: gettext("Code...")},
      %{
        label: gettext("Commercial Name"),
        field: :search_name,
        placeholder: gettext("Name...")
      },
      %{
        label: gettext("Active Substance (DCI)"),
        field: :search_active_substance,
        placeholder: gettext("Substance...")
      },
      %{label: gettext("ATC Code"), field: :search_atc_code, placeholder: gettext("ATC...")}
    ]

    socket =
      socket
      |> BreadcrumbHelper.assign_breadcrumbs(__MODULE__, :index, params)
      |> assign(:upload_ref, @upload_ref)
      |> assign(:import_processing, false)
      |> assign(:background_import_active, false)
      |> assign(:import_modal, false)
      |> assign_new_session_values(session)
      |> assign(:current_path, ~p"/backoffice/nomenclature/drugs")
      |> assign(:sort_by, sort_by)
      |> assign(:sort_direction, sort_direction)
      |> assign_search_form(initial_search_params)
      |> assign_drugs(initial_search_params, page)
      |> assign_live_action(params)
      |> assign_drug_for_form(socket.assigns.live_action, params)
      |> assign_page_title()
      |> assign(columns: columns, filters: filters)
      |> assign(columns: columns, filters: filters)
      |> assign(show_row_number: true)
      |> assign(query_params: query_params)
      |> assign_patch_return_to()
      |> assign_actions()
      |> assign_actions()
      |> allow_upload(@upload_ref,
        accept: ~w(.xml),
        max_entries: 1,
        auto_upload: false,
        max_file_size: @max_file_size_bytes
      )

    {:ok, socket, temporary_assigns: [drugs: [], page: nil]}
  end

  defp get_sort_params(params) do
    sort_by_str = params["sort_by"] || "name"
    sort_direction_str = params["sort_direction"] || "asc"

    sort_by = String.to_atom(sort_by_str)
    sort_direction = if sort_direction_str == "desc", do: :desc, else: :asc

    {sort_by, sort_direction}
  end

  defp assign_live_action(socket, params) do
    action_str = params["action"] || Atom.to_string(socket.assigns.live_action || :index)
    assign(socket, :live_action, String.to_existing_atom(action_str))
  end

  @impl true
  def handle_params(params, url_string, socket) do
    socket =
      BreadcrumbHelper.assign_breadcrumbs(
        socket,
        __MODULE__,
        socket.assigns.live_action,
        params
      )

    page = get_page_param(params)

    {sort_by, sort_direction} = get_sort_params(params)

    live_action_str =
      Map.get(params, "action", Atom.to_string(socket.assigns.live_action || :index))

    live_action = String.to_existing_atom(live_action_str)
    url_search_params = extract_search_params_from_url(params)

    query_params =
      Map.merge(
        url_search_params,
        %{
          "sort_by" => Atom.to_string(sort_by),
          "sort_direction" => Atom.to_string(sort_direction),
          "page" => to_string(page)
        }
      )

    socket =
      socket
      |> assign(:current_path, URI.parse(url_string).path)
      |> assign_drug_for_form(live_action, params)
      |> assign(:live_action, live_action)
      |> assign(:sort_by, sort_by)
      |> assign(:sort_direction, sort_direction)
      |> assign_search_form(url_search_params)
      |> assign_drugs(url_search_params, page)
      |> assign_page_title()
      |> assign(:query_params, query_params)
      |> assign_patch_return_to()
      |> assign_actions()
      |> assign_actions()

    {:noreply, socket}
  end

  defp extract_search_params_from_url(params) do
    search_fields = [
      "search_code",
      "search_name",
      "search_atc_code",
      "search_active_substance",
      "search_inserted_by",
      "search_updated_by"
    ]

    search_fields
    |> Enum.map(fn field -> {field, Map.get(params, field, "")} end)
    |> Map.new()
  end

  defp assign_drug_for_form(socket, :edit, %{"id" => encrypted_id}) do
    if should_reload_form?(socket, encrypted_id) do
      load_drug_for_edit(socket, encrypted_id)
    else
      socket
    end
  end

  defp assign_drug_for_form(socket, :new, _params) do
    assign(socket,
      drug: %Drug{},
      changeset: DrugsNomenclature.change_drug(%Drug{}, socket.assigns.current_user)
    )
  end

  defp assign_drug_for_form(socket, _action, _params) do
    assign(socket, drug: nil, changeset: nil)
  end

  @impl true
  def handle_event("sort", %{"field" => field_str}, socket) do
    field = String.to_atom(field_str)
    current_sort_by = socket.assigns.sort_by
    current_sort_dir = socket.assigns.sort_direction

    new_sort_dir =
      if field == current_sort_by do
        if current_sort_dir == :asc, do: :desc, else: :asc
      else
        :asc
      end

    current_page = Map.get(socket.assigns.query_params, "page", "1")

    all_params =
      socket.assigns.query_params
      |> Map.merge(%{
        "sort_by" => Atom.to_string(field),
        "sort_direction" => Atom.to_string(new_sort_dir),
        "page" => current_page
      })

    {:noreply, push_patch(socket, to: ~p"/backoffice/nomenclature/drugs?#{all_params}")}
  end

  @impl true
  def handle_event("search", %{"search" => search_params}, socket) do
    do_search(socket, search_params)
  end

  @impl true
  def handle_event("search", search_params, socket) when is_map(search_params) do
    do_search(socket, search_params)
  end

  @impl true
  def handle_event("clear_search", _value, socket) do
    {:noreply, push_patch(socket, to: ~p"/backoffice/nomenclature/drugs")}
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
              worker: DrugsImportWorker,
              pubsub_topic: @pubsub_topic,
              resource_label: "Drugs"
            )

          {:noreply, updated_socket}
      end
    end
  end

  @impl true
  def handle_event("validate_upload", _params, socket), do: {:noreply, socket}

  @impl true
  def handle_info(
        {:prepare_oban_job_with_copied_file, copied_file_path, original_filename},
        socket
      ) do
    case ImportHandler.enqueue_oban_job(socket, copied_file_path, original_filename,
           worker: DrugsImportWorker,
           pubsub_topic: @pubsub_topic,
           resource_label: "Drugs"
         ) do
      {:ok, _oban_job} ->
        socket =
          socket
          |> put_flash(
            :info,
            Gettext.gettext(
              HospitalManagerWeb.Gettext,
              "XML import for '%{filename}' started. Please wait...",
              filename: original_filename
            )
          )
          |> assign(:background_import_active, true)
          |> assign(:import_modal, false)
          |> assign(:import_processing, false)

        {:noreply, socket}

      {:error, _reason} ->
        socket =
          socket
          |> put_flash(
            :error,
            Gettext.gettext(
              HospitalManagerWeb.Gettext,
              "Failed to start XML import (Oban error) for '%{filename}'.",
              filename: original_filename
            )
          )
          |> assign(:import_processing, false)

        {:noreply, socket}
    end
  end

  @impl true
  def handle_info(%Phoenix.Socket.Broadcast{payload: %{status: status, message: message}}, socket) do
    socket =
      socket
      |> assign(:background_import_active, false)
      |> put_flash(
        (status == :ok && :info) || (status == :warning && :warning) || :error,
        message
      )
      |> load_current_page()

    {:noreply, socket}
  end

  @impl true
  def handle_info(
        {HospitalManagerWeb.Live.Components.ModalFormComponent, {:saved, _item}},
        socket
      ) do
    return_path = socket.assigns.patch_return_to

    socket =
      socket
      |> put_flash(:info, gettext("Drug saved successfully."))
      |> push_navigate(to: return_path)

    {:noreply, socket}
  end

  defp load_current_page(socket) do
    search_params = socket.assigns.search_form.params || %{}
    current_page = get_in(socket.assigns, [:page, :page_number]) || 1

    drugs_page =
      HospitalManager.DrugsNomenclature.list_drugs(%{
        "page" => to_string(current_page),
        "page_size" => to_string(@default_page_size),
        "search_code" => Map.get(search_params, "search_code", ""),
        "search_name" => Map.get(search_params, "search_name", ""),
        "search_active_substance" => Map.get(search_params, "search_active_substance", ""),
        "search_atc_code" => Map.get(search_params, "search_atc_code", ""),
        "search_inserted_by" => Map.get(search_params, "search_inserted_by", ""),
        "search_updated_by" => Map.get(search_params, "search_updated_by", ""),
        "sort_by" => to_string(socket.assigns.sort_by),
        "sort_direction" => to_string(socket.assigns.sort_direction)
      })

    socket
    |> assign(:drugs, drugs_page.entries)
    |> assign(:page, drugs_page)
    |> assign(:total_pages, drugs_page.total_pages)
  end

  defp get_page_param(params) do
    case Integer.parse(params["page"] || "1") do
      {page, ""} when page > 0 -> page
      _ -> 1
    end
  end

  defp assign_new_session_values(socket, session) do
    assign_new(socket, :current_user, fn -> Map.get(session, "current_user") end)
  end

  defp code_cell(assigns), do: ~H(<span class="font-medium text-gray-900">{@row.code}</span>)

  defp text_cell(assigns) do
    assigns = Map.put(assigns, :text_value, Map.get(assigns.row, assigns.key))

    ~H"""
    <span class="truncate" title={@text_value}>
      {@text_value}
    </span>
    """
  end

  defp simple_text_cell(assigns) do
    assigns = Map.put(assigns, :text_value, Map.get(assigns.row, assigns.key))

    ~H"""
    <span>{@text_value}</span>
    """
  end

  defp date_cell(assigns) do
    ~H"""
    <span>{if @row.valid_from, do: Calendar.strftime(@row.valid_from, "%d-%m-%Y"), else: "-"}</span>
    """
  end

  defp do_search(socket, search_params) do
    current_params = socket.assigns.search_form.params || %{}

    merged_params =
      current_params
      |> Map.merge(search_params)
      |> Enum.filter(fn {_k, v} -> v != nil && v != "" end)
      |> Map.new()

    all_params =
      merged_params
      |> Map.merge(%{
        "sort_by" => socket.assigns.sort_by,
        "sort_direction" => socket.assigns.sort_direction
      })
      |> Map.drop(["page"])

    {:noreply, push_patch(socket, to: ~p"/backoffice/nomenclature/drugs?#{all_params}")}
  end

  defp assign_drugs(socket, search_params_map, page_num) do
    string_keyed_search_params =
      (search_params_map || %{})
      |> Enum.map(fn
        {k, v} when is_binary(k) -> {k, v}
        {k, v} when is_atom(k) -> {Atom.to_string(k), v}
        _ -> nil
      end)
      |> Enum.reject(fn entry -> is_nil(entry) end)
      |> Map.new()

    context_params =
      string_keyed_search_params
      |> Map.merge(%{
        "page" => page_num,
        "page_size" => @default_page_size,
        "sort_by" => socket.assigns.sort_by,
        "sort_direction" => socket.assigns.sort_direction
      })

    paginated_result = DrugsNomenclature.list_drugs(context_params)
    assign(socket, drugs: paginated_result.entries, page: paginated_result)
  end

  defp assign_search_form(socket, submitted_string_keyed_params) do
    fields_with_types = %{
      search_code: :string,
      search_name: :string,
      search_atc_code: :string,
      search_active_substance: :string,
      search_inserted_by: :string,
      search_updated_by: :string
    }

    complete_params =
      fields_with_types
      |> Map.keys()
      |> Enum.map(fn field -> {Atom.to_string(field), ""} end)
      |> Map.new()
      |> Map.merge(submitted_string_keyed_params || %{})

    atom_keyed_params_for_cast =
      complete_params
      |> Enum.reduce(%{}, &reduce_search_params_for_cast(&1, &2, fields_with_types))

    changeset =
      Ecto.Changeset.cast(
        {%{}, fields_with_types},
        atom_keyed_params_for_cast,
        Map.keys(fields_with_types)
      )

    assign(socket, :search_form, FormData.to_form(changeset, as: :search))
  end

  defp reduce_search_params_for_cast({string_key, value}, acc, fields_with_types) do
    if String.starts_with?(string_key, "search_") do
      atom_key = String.to_atom(string_key)
      if Map.has_key?(fields_with_types, atom_key), do: Map.put(acc, atom_key, value), else: acc
    else
      acc
    end
  end

  defp assign_page_title(socket) do
    page_title =
      case socket.assigns.live_action do
        :new -> gettext("Add New Drug")
        :edit -> gettext("Edit Drug")
        _ -> gettext("Drug Catalog")
      end

    assign(socket, :page_title, page_title)
  end

  defp assign_patch_return_to(socket) do
    current_page =
      case Map.get(socket.assigns.query_params, "page") do
        nil ->
          case socket.assigns.page do
            %{page_number: page_num} when page_num > 1 -> to_string(page_num)
            _ -> "1"
          end

        page_str ->
          page_str
      end

    all_current_params =
      socket.assigns.query_params
      |> Map.put("page", current_page)

    patch_return_to = ~p"/backoffice/nomenclature/drugs?#{all_current_params}"
    assign(socket, :patch_return_to, patch_return_to)
  end

  defp assign_actions(socket) do
    return_path = socket.assigns.patch_return_to

    actions = [
      %{
        component: fn assigns ->
          encrypted_id = encrypt_id(assigns.row.id)
          separator = if String.contains?(return_path, "?"), do: "&", else: "?"
          edit_path = "#{return_path}#{separator}action=edit&id=#{encrypted_id}"

          assigns = assign(assigns, :edit_path, edit_path)

          ~H"""
          <.link patch={@edit_path} class="text-blue-600 hover:text-blue-800" title={gettext("Edit")}>
            <.icon name="hero-pencil-solid" class="w-4 h-4" />
          </.link>
          """
        end
      }
    ]

    assign(socket, :actions, actions)
  end

  defp should_reload_form?(socket, encrypted_id) do
    socket.assigns.live_action != :edit or
      case decrypt_id(encrypted_id) do
        {:ok, id} -> get_in(socket.assigns, [:drug, :id]) != id
        _ -> true
      end
  end

  defp load_drug_for_edit(socket, encrypted_id) do
    case decrypt_id(encrypted_id) do
      {:ok, id} -> handle_drug_load(socket, id)
      {:error, :invalid} -> handle_invalid_drug_id(socket)
    end
  end

  defp handle_drug_load(socket, id) do
    case DrugsNomenclature.get_drug(id) do
      %Drug{} = drug ->
        assign(socket,
          drug: drug,
          changeset: DrugsNomenclature.change_drug(drug, socket.assigns.current_user)
        )

      nil ->
        socket
        |> put_flash(:error, gettext("Drug not found."))
        |> assign(live_action: :index, drug: nil, changeset: nil)
    end
  end

  defp handle_invalid_drug_id(socket) do
    socket
    |> put_flash(:error, gettext("Something went wrong. Please try again."))
    |> assign(live_action: :index, drug: nil, changeset: nil)
  end
end
