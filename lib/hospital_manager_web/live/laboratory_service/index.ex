defmodule HospitalManagerWeb.Live.LaboratoryService.Index do
  @moduledoc """
  The LiveView for managing Laboratory Service entries, including import functionality.
  """
  use HospitalManagerWeb, :live_view

  alias HospitalManager.ImportHandler
  alias HospitalManager.LaboratoryServicesNomenclature
  alias HospitalManager.Nomenclatures.LaboratoryService
  alias HospitalManager.Utils.BreadcrumbHelper
  alias HospitalManager.Utils.SelectOptions
  alias HospitalManagerWeb.Live.Components.ModalFormComponent

  import HospitalManager.Utils.LiveViewHelpers

  @upload_ref :lab_services_xml_upload
  @pubsub_topic "oban_import_status_lab_services"
  @max_file_size_bytes 100 * 1_024 * 1_024
  @per_page 15

  @impl true
  def mount(params, _session, socket) do
    current_user = socket.assigns.current_user
    socket = ImportHandler.subscribe_pubsub(socket, @pubsub_topic)

    filters_config = [
      %{label: gettext("Code"), field: :code, placeholder: gettext("Filter by code...")},
      %{label: gettext("Name"), field: :name, placeholder: gettext("Filter by name...")}
    ]

    initial_filters = %{
      "code" => "",
      "name" => "",
      "search_inserted_by" => "",
      "search_updated_by" => ""
    }

    search_form = to_form(initial_filters, as: :filters)

    service_type_options = SelectOptions.translated_laboratory_service_type_options()

    socket =
      socket
      |> BreadcrumbHelper.assign_breadcrumbs(__MODULE__, :index, params)
      |> assign(current_user: current_user)
      |> assign(
        page_title: gettext("Laboratory Services"),
        page_number: 1,
        filters: initial_filters,
        sort_by: :name,
        sort_direction: :asc,
        import_modal: false,
        import_processing: false,
        background_import_active: false,
        upload_ref: @upload_ref,
        current_path: ~p"/backoffice/nomenclature/laboratory-services",
        query_params: %{},
        filters_config: filters_config,
        search_form: search_form,
        on_clear_path: ~p"/backoffice/nomenclature/laboratory-services",
        on_clear_event: "clear_search",
        modal_action: nil,
        modal_service: nil,
        modal_changeset: nil,
        rows: [],
        page: nil,
        live_action: :index,
        show_modal: false,
        service: nil,
        changeset: nil,
        show_row_number: true,
        service_type_options: service_type_options,
        patch_return_to: ~p"/backoffice/nomenclature/laboratory-services",
        columns: [],
        actions: []
      )
      |> allow_upload(@upload_ref,
        accept: ~w(.xml),
        max_entries: 1,
        auto_upload: false,
        max_file_size: @max_file_size_bytes
      )

    {:ok, load_page(socket), temporary_assigns: [rows: [], page: nil]}
  end

  @impl true
  def handle_params(params, _uri, socket) do
    socket =
      BreadcrumbHelper.assign_breadcrumbs(
        socket,
        __MODULE__,
        socket.assigns.live_action,
        params
      )

    page = LaboratoryServicesNomenclature.list_laboratory_services(params)
    page_number = page.page_number

    socket
    |> assign(page: page, services: page.entries, page_number: page_number)
    |> assign(url_params: params)
    |> assign_page_and_sort_params(params)
    |> assign_columns_and_actions()
    |> fetch_and_assign_data(params)
    |> set_modal_state_from_params(params)
    |> assign_patch_return_to(params)
    |> assign_search_form(params)
    |> then(&{:noreply, &1})
  end

  @impl true
  def handle_event("validate_import", _params, socket) do
    {:noreply, socket}
  end

  @impl true
  def handle_event("show_import_modal", _params, socket),
    do: {:noreply, assign(socket, :import_modal, true)}

  @impl true
  def handle_event("hide_import_modal", _params, socket),
    do: {:noreply, assign(socket, :import_modal, false)}

  def handle_event("clear_search", _, socket) do
    {:noreply, push_patch(socket, to: ~p"/backoffice/nomenclature/laboratory-services")}
  end

  @impl true
  def handle_event("search", %{"filters" => search_params}, socket) do
    do_search(socket, search_params)
  end

  def handle_event("search", search_params, socket) when is_map(search_params) do
    do_search(socket, search_params)
  end

  def handle_event("sort", %{"field" => field}, socket) do
    current_page = socket.assigns.page_number

    new_sort_dir =
      if socket.assigns.sort_direction == :asc,
        do: :desc,
        else: :asc

    params =
      socket.assigns.query_params
      |> Map.put("sort_by", field)
      |> Map.put("sort_direction", to_string(new_sort_dir))
      |> Map.put("page", to_string(current_page))

    {:noreply,
     push_patch(socket,
       to: ~p"/backoffice/nomenclature/laboratory-services?#{params}"
     )}
  end

  @impl true
  def handle_event("show_add_modal", _params, socket) do
    changeset =
      LaboratoryService.changeset(
        %LaboratoryService{},
        %{},
        socket.assigns.current_user
      )

    socket =
      socket
      |> assign(
        live_action: :new,
        show_modal: true,
        service: %LaboratoryService{},
        changeset: changeset
      )

    {:noreply, socket}
  end

  @impl true
  def handle_event("hide_modal", _params, socket) do
    {:noreply, push_patch(socket, to: socket.assigns.patch_return_to)}
  end

  @impl true
  def handle_event("validate_modal", %{"item" => params}, socket) do
    changeset =
      LaboratoryService.changeset(
        socket.assigns.service,
        params,
        socket.assigns.current_user
      )
      |> Map.put(:action, :validate)

    {:noreply, assign(socket, changeset: changeset)}
  end

  @impl true
  def handle_event("save_modal", %{"item" => params}, socket) do
    current_user = socket.assigns.current_user

    case socket.assigns.live_action do
      :new ->
        case LaboratoryServicesNomenclature.create_service(params, current_user) do
          {:ok, _service} ->
            socket =
              socket
              |> put_flash(:info, gettext("Service created successfully."))
              |> assign(show_modal: false)

            {:noreply, push_patch(socket, to: socket.assigns.patch_return_to)}

          {:error, changeset} ->
            {:noreply, assign(socket, changeset: changeset)}
        end

      :edit ->
        service = socket.assigns.service

        case LaboratoryServicesNomenclature.update_service(service, params, current_user) do
          {:ok, _service} ->
            socket =
              socket
              |> put_flash(:info, gettext("Service updated successfully."))
              |> assign(show_modal: false)

            {:noreply, push_patch(socket, to: socket.assigns.patch_return_to)}

          {:error, changeset} ->
            {:noreply, assign(socket, changeset: changeset)}
        end

      _ ->
        socket = put_flash(socket, :error, gettext("Could not save. Unexpected form state."))
        {:noreply, push_patch(socket, to: socket.assigns.patch_return_to)}
    end
  end

  @impl true
  def handle_event("upload_xml", _params, socket) do
    upload_dir = Path.join([:code.priv_dir(:hospital_manager), "uploads", "imports"])
    File.mkdir_p!(upload_dir)

    consumed_entries =
      consume_uploaded_entries(socket, @upload_ref, fn %{path: temp_path}, entry ->
        dest_filename =
          "#{Ecto.UUID.generate()}-#{entry.client_name}" |> String.replace(~r/\s+/, "_")

        dest_path = Path.join(upload_dir, dest_filename)

        File.cp!(temp_path, dest_path)

        {:ok, %{persistent_path: dest_path, original_filename: entry.client_name}}
      end)

    case consumed_entries do
      [] ->
        {:noreply, put_flash(socket, :error, gettext("Please select a valid XML file."))}

      [%{persistent_path: path, original_filename: filename} | _] ->
        case HospitalManager.ImportHandler.enqueue_oban_job(
               socket,
               path,
               filename,
               worker: HospitalManager.Workers.LaboratoryServicesImportWorker,
               pubsub_topic: @pubsub_topic,
               resource_label: "LaboratoryServices"
             ) do
          {:ok, _oban_job} ->
            socket =
              socket
              |> put_flash(
                :info,
                gettext("XML import for '%{filename}' started. Please wait...",
                  filename: filename
                )
              )
              |> assign(
                background_import_active: true,
                import_modal: false,
                import_processing: false
              )

            {:noreply, socket}

          {:error, _reason} ->
            File.rm(path)

            socket =
              socket
              |> put_flash(
                :error,
                gettext("Failed to start XML import (Oban error) for '%{filename}'.",
                  filename: filename
                )
              )
              |> assign(import_processing: false)

            {:noreply, socket}
        end
    end
  end

  @impl true
  def handle_info(%Phoenix.Socket.Broadcast{payload: %{status: status, message: message}}, socket) do
    socket =
      socket
      |> assign(background_import_active: false, import_modal: false)
      |> put_flash((status == :ok && :info) || :error, message)

    send(self(), :reload_data)

    {:noreply, socket}
  end

  @impl true
  def handle_info(
        {:prepare_oban_job_with_copied_file, copied_file_path, original_filename},
        socket
      ) do
    case HospitalManager.ImportHandler.enqueue_oban_job(
           socket,
           copied_file_path,
           original_filename,
           worker: HospitalManager.Workers.LaboratoryServicesImportWorker,
           pubsub_topic: @pubsub_topic,
           resource_label: "LaboratoryServices"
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
  def handle_info(:reload_data, socket) do
    handle_params(socket.assigns.url_params, nil, socket)
  end

  @impl true
  def handle_info({ModalFormComponent, {:saved, _item}}, socket) do
    socket
    |> put_flash(:info, "Service saved successfully.")
    |> push_patch(to: socket.assigns.patch_return_to)
    |> then(&{:noreply, &1})
  end

  defp assign_page_and_sort_params(socket, params) do
    sort_by = String.to_atom(params["sort_by"] || "name")
    sort_direction = String.to_atom(params["sort_direction"] || "asc")

    query_params =
      Map.take(params, [
        "code",
        "name",
        "search_inserted_by",
        "search_updated_by",
        "sort_by",
        "sort_direction",
        "page"
      ])

    assign(socket,
      sort_by: sort_by,
      sort_direction: sort_direction,
      query_params: query_params
    )
  end

  defp fetch_and_assign_data(socket, params) do
    page = LaboratoryServicesNomenclature.list_laboratory_services(params)

    filters_config = [
      %{label: gettext("Code"), field: :code, placeholder: gettext("Filter by code...")},
      %{label: gettext("Name"), field: :name, placeholder: gettext("Filter by name...")}
    ]

    query_params_for_grid =
      Map.take(params, [
        "code",
        "name",
        "search_inserted_by",
        "search_updated_by",
        "sort_by",
        "sort_direction",
        "page"
      ])

    socket
    |> assign(
      page: page,
      services: page.entries,
      page_number: page.page_number,
      sort_by: String.to_atom(params["sort_by"] || "name"),
      sort_direction: String.to_atom(params["sort_direction"] || "asc"),
      filters_config: filters_config,
      query_params: query_params_for_grid
    )
    |> assign_search_form(params)
    |> assign_columns_and_actions()
    |> assign_patch_return_to(params)
  end

  defp set_modal_state_from_params(socket, %{"action" => "edit", "id" => encrypted_id}) do
    case decrypt_id(encrypted_id) do
      {:ok, id} ->
        service = LaboratoryServicesNomenclature.get_laboratory_service!(id)

        assign(socket,
          live_action: :edit,
          show_modal: true,
          service: service,
          changeset:
            LaboratoryService.changeset(
              service,
              %{},
              socket.assigns.current_user
            )
        )

      {:error, :invalid} ->
        socket
        |> put_flash(:error, gettext("Invalid service ID"))
        |> assign(live_action: :index, show_modal: false)
    end
  end

  defp set_modal_state_from_params(socket, %{"action" => "new"}) do
    assign(socket,
      live_action: :new,
      show_modal: true,
      service: %LaboratoryService{},
      changeset:
        LaboratoryService.changeset(
          %LaboratoryService{},
          %{},
          socket.assigns.current_user
        )
    )
  end

  defp set_modal_state_from_params(socket, _),
    do: assign(socket, live_action: :index, show_modal: false)

  defp assign_patch_return_to(socket, params) do
    # Keep all params except action and id for return path
    clean_params = params |> Map.drop(["action", "id"])

    assign(
      socket,
      :patch_return_to,
      ~p"/backoffice/nomenclature/laboratory-services?#{clean_params}"
    )
  end

  defp assign_search_form(socket, params) do
    fields_with_types = %{
      code: :string,
      name: :string,
      search_inserted_by: :string,
      search_updated_by: :string
    }

    changeset =
      Ecto.Changeset.cast({%{}, fields_with_types}, params, Map.keys(fields_with_types))

    assign(socket, :search_form, to_form(changeset, as: "filters"))
  end

  defp assign_columns_and_actions(socket) do
    columns = [
      %{
        header: gettext("Code"),
        key: :code,
        field: :code,
        component: fn assigns ->
          ~H"""
          <span>{Map.get(@row, @key)}</span>
          """
        end
      },
      %{
        header: gettext("Name"),
        key: :name,
        field: :name,
        component: fn assigns ->
          ~H"""
          <span>{Map.get(@row, @key)}</span>
          """
        end
      },
      %{
        header: gettext("Valid From"),
        key: :valid_from,
        field: :valid_from,
        component: fn assigns ->
          ~H"""
          <span>
            <%= if date = Map.get(@row, @key) do %>
              {Calendar.strftime(date, "%d-%m-%Y")}
            <% else %>
              –
            <% end %>
          </span>
          """
        end
      },
      %{
        header: gettext("Valid To"),
        key: :valid_to,
        field: :valid_to,
        component: fn assigns ->
          ~H"""
          <span>
            <%= if date = Map.get(@row, @key) do %>
              {Calendar.strftime(date, "%d-%m-%Y")}
            <% else %>
              –
            <% end %>
          </span>
          """
        end
      },
      %{
        header: gettext("Service Type"),
        key: :service_type,
        field: :service_type,
        component: fn assigns ->
          ~H"""
          <span>
            {SelectOptions.laboratory_service_type_label(Map.get(@row, @key))}
          </span>
          """
        end
      }
    ]

    actions = [
      %{
        component: fn assigns ->
          encrypted_id = encrypt_id(assigns.row.id)
          # Build the current query params
          page_num = if assigns[:page], do: assigns.page.page_number, else: 1

          current_params =
            Map.merge(
              socket.assigns.query_params,
              %{"page" => to_string(page_num)}
            )

          # Add action and id
          edit_params = Map.merge(current_params, %{"action" => "edit", "id" => encrypted_id})

          edit_path = ~p"/backoffice/nomenclature/laboratory-services?#{edit_params}"
          assigns = assign(assigns, :edit_path, edit_path)

          ~H"""
          <.link patch={@edit_path} class="text-blue-600 hover:text-blue-800" title={gettext("Edit")}>
            <.icon name="hero-pencil-solid" class="w-4 h-4" />
          </.link>
          """
        end
      }
    ]

    assign(socket,
      columns: columns,
      actions: actions,
      on_clear_event: "clear_search",
      on_clear_path: nil
    )
  end

  defp do_search(socket, search_params) do
    filters =
      Map.take(search_params, ["code", "name", "search_inserted_by", "search_updated_by"])

    active_filters =
      Enum.reject(filters, fn {_k, v} -> v in [nil, ""] end)
      |> Map.new()

    sorting_params = Map.take(socket.assigns.query_params, ["sort_by", "sort_direction"])

    new_params = Map.merge(sorting_params, active_filters)

    {:noreply,
     push_patch(socket, to: ~p"/backoffice/nomenclature/laboratory-services?#{new_params}")}
  end

  defp load_page(socket) do
    %{
      page_number: page_number,
      filters: filters,
      sort_by: sort_by,
      sort_direction: sort_direction
    } = socket.assigns

    params =
      Map.merge(filters, %{
        "page" => page_number,
        "page_size" => @per_page,
        "sort_by" => to_string(sort_by),
        "sort_direction" => to_string(sort_direction)
      })

    page = LaboratoryServicesNomenclature.list_laboratory_services(params)

    socket
    |> assign(
      page: page,
      rows: page.entries,
      services: page.entries,
      show_row_number: true,
      row_id: fn r -> "service-#{r.id}" end,
      query_params: params
    )
  end
end
