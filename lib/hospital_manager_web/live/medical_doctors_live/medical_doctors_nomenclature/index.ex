defmodule HospitalManagerWeb.MedicalDoctorsLive.MedicalDoctorsNomenclature.Index do
  @moduledoc """
  LiveView for displaying and managing the doctors.
  """

  use HospitalManagerWeb, :live_view
  import Phoenix.Component
  import Phoenix.LiveView
  import HospitalManager.Utils.LiveViewHelpers

  alias HospitalManager.MedicalDoctorsNomenclature
  alias HospitalManager.Nomenclature.MedicalDoctor
  alias HospitalManager.Utils.BreadcrumbHelper
  alias HospitalManagerWeb.Live.Components.ModalFormComponent

  @upload_ref :doctors_xml_upload
  @max_file_size_bytes 1_000 * 1_024 * 1_024
  @pubsub_topic "oban_import_status_doctors"

  @impl true
  def mount(params, session, socket) do
    filters = %{
      "search_full_name" => "",
      "search_inserted_by" => "",
      "search_updated_by" => ""
    }

    search_form = to_form(filters, as: :filters)

    page =
      MedicalDoctorsNomenclature.list_doctors(%{
        "page" => 1,
        "sort_by" => "full_name",
        "sort_direction" => "asc",
        "search_full_name" => "",
        "search_inserted_by" => "",
        "search_updated_by" => ""
      })

    socket =
      socket
      |> BreadcrumbHelper.assign_breadcrumbs(__MODULE__, :index, params)
      |> assign_new_session_values(session)
      |> assign(:filters, filters)
      |> assign(:search_form, search_form)
      |> assign(:columns, columns())
      |> assign(:sort_by, :full_name)
      |> assign(:sort_direction, :asc)
      |> assign(:query_params, %{})
      |> assign(:page_title, gettext("Doctors Nomenclature"))
      |> assign(:current_path, ~p"/backoffice/nomenclature/doctors")
      |> assign(:page, page)
      |> assign(:actions, actions())
      |> assign(:import_modal, false)
      |> assign(:import_processing, false)
      |> assign(:background_import_active, false)
      |> assign(:upload_ref, @upload_ref)
      |> allow_upload(@upload_ref,
        accept: ~w(.xml),
        max_entries: 1,
        auto_upload: false,
        max_file_size: @max_file_size_bytes
      )

    socket = HospitalManager.ImportHandler.subscribe_pubsub(socket, @pubsub_topic)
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
            HospitalManager.ImportHandler.handle_upload_and_enqueue(
              assign(socket, :import_processing, true),
              entry,
              worker: HospitalManager.Workers.MedicalDoctorsImportWorker,
              pubsub_topic: @pubsub_topic,
              resource_label: "Doctors"
            )

          {:noreply, updated_socket}
      end
    end
  end

  @impl true
  def handle_event("validate_upload", _params, socket) do
    {:noreply, socket}
  end

  def handle_event("search", %{"filters" => filters}, socket),
    do: handle_event("search", filters, socket)

  def handle_event("search", filters, socket) do
    search_full_name = Map.get(filters, "search_full_name", "")
    search_inserted_by = Map.get(filters, "search_inserted_by", "")
    search_updated_by = Map.get(filters, "search_updated_by", "")

    current_filters = socket.assigns.filters || %{}
    current_search = Map.get(current_filters, "search_full_name", "")
    current_inserted_by = Map.get(current_filters, "search_inserted_by", "")
    current_updated_by = Map.get(current_filters, "search_updated_by", "")

    if String.trim(search_full_name) == String.trim(current_search) and
         String.trim(search_inserted_by) == String.trim(current_inserted_by) and
         String.trim(search_updated_by) == String.trim(current_updated_by) do
      page =
        MedicalDoctorsNomenclature.list_doctors(%{
          "page" => (socket.assigns.page && socket.assigns.page.page_number) || 1,
          "sort_by" => Atom.to_string(socket.assigns.sort_by),
          "sort_direction" => Atom.to_string(socket.assigns.sort_direction),
          "search_full_name" => search_full_name,
          "search_inserted_by" => search_inserted_by,
          "search_updated_by" => search_updated_by
        })

      new_filters = %{
        "search_full_name" => search_full_name,
        "search_inserted_by" => search_inserted_by,
        "search_updated_by" => search_updated_by
      }

      search_form = to_form(new_filters, as: :filters)

      query_params = %{
        "search_full_name" => search_full_name,
        "search_inserted_by" => search_inserted_by,
        "search_updated_by" => search_updated_by,
        "page" => (socket.assigns.page && socket.assigns.page.page_number) || 1,
        "sort_by" => Atom.to_string(socket.assigns.sort_by),
        "sort_direction" => Atom.to_string(socket.assigns.sort_direction)
      }

      {:noreply,
       socket
       |> assign(:filters, new_filters)
       |> assign(:search_form, search_form)
       |> assign(:page, page)
       |> assign(:query_params, query_params)}
    else
      query_params = %{
        "search_full_name" => search_full_name,
        "search_inserted_by" => search_inserted_by,
        "search_updated_by" => search_updated_by,
        "page" => 1,
        "sort_by" => Atom.to_string(socket.assigns.sort_by),
        "sort_direction" => Atom.to_string(socket.assigns.sort_direction)
      }

      {:noreply, push_patch(socket, to: ~p"/backoffice/nomenclature/doctors?#{query_params}")}
    end
  end

  def handle_event("clear_search", _params, socket) do
    {:noreply, push_patch(socket, to: ~p"/backoffice/nomenclature/doctors")}
  end

  @impl true
  def handle_event("sort", %{"field" => field_str}, socket) do
    field = String.to_existing_atom(field_str)
    current_sort_by = socket.assigns.sort_by
    current_sort_dir = socket.assigns.sort_direction

    new_sort_dir =
      if field == current_sort_by do
        if current_sort_dir == :asc, do: :desc, else: :asc
      else
        :asc
      end

    current_filters = socket.assigns.filters || %{}
    search_full_name = Map.get(current_filters, "search_full_name", "")
    search_inserted_by = Map.get(current_filters, "search_inserted_by", "")
    search_updated_by = Map.get(current_filters, "search_updated_by", "")

    query_params = %{
      "search_full_name" => search_full_name,
      "search_inserted_by" => search_inserted_by,
      "search_updated_by" => search_updated_by,
      "page" => 1,
      "sort_by" => field,
      "sort_direction" => new_sort_dir
    }

    {:noreply,
     socket
     |> assign(:query_params, query_params)
     |> push_patch(to: ~p"/backoffice/nomenclature/doctors?#{query_params}")}
  end

  @impl true
  def handle_params(%{"id" => encrypted_id}, _url, socket)
      when socket.assigns.live_action == :edit do
    case decrypt_id(encrypted_id) do
      {:ok, id} ->
        doctor = MedicalDoctorsNomenclature.get_doctor_by_id(id)
        page = (socket.assigns.page && socket.assigns.page.page_number) || 1

        {:noreply,
         socket
         |> assign(:modal_title, "Edit Doctor")
         |> assign(:doctor, doctor)
         |> assign(
           :changeset,
           MedicalDoctorsNomenclature.change_doctor(doctor, %{}, socket.assigns.current_user)
         )
         |> assign(:patch_return_to, ~p"/backoffice/nomenclature/doctors?page=#{page}")}

      {:error, :invalid} ->
        {:noreply,
         socket
         |> put_flash(:error, gettext("Something went wrong. Please try again."))
         |> push_patch(to: ~p"/backoffice/nomenclature/doctors")}
    end
  end

  def handle_params(_params, _url, socket) when socket.assigns.live_action == :new do
    page = (socket.assigns.page && socket.assigns.page.page_number) || 1

    {:noreply,
     socket
     |> assign(:modal_title, "Add Doctor")
     |> assign(:doctor, %MedicalDoctor{})
     |> assign(
       :changeset,
       MedicalDoctorsNomenclature.change_doctor(
         %MedicalDoctor{},
         %{},
         socket.assigns.current_user
       )
     )
     |> assign(:patch_return_to, ~p"/backoffice/nomenclature/doctors?page=#{page}")}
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

    live_action =
      case Map.get(params, "action") do
        "new" -> :new
        "edit" -> :edit
        _ -> nil
      end

    socket = assign(socket, live_action: live_action)

    filters = %{
      "search_full_name" => Map.get(params, "search_full_name", ""),
      "search_inserted_by" => Map.get(params, "search_inserted_by", ""),
      "search_updated_by" => Map.get(params, "search_updated_by", "")
    }

    search_full_name = filters["search_full_name"]
    search_inserted_by = filters["search_inserted_by"]
    search_updated_by = filters["search_updated_by"]
    page_number = Map.get(params, "page", "1") |> String.to_integer()

    sort_by =
      params |> Map.get("sort_by", "full_name") |> then(&safe_to_existing_atom(&1, :full_name))

    sort_direction = params |> Map.get("sort_direction", "asc") |> String.to_atom()

    query_params = %{
      "search_full_name" => search_full_name,
      "search_inserted_by" => search_inserted_by,
      "search_updated_by" => search_updated_by,
      "page" => page_number,
      "sort_by" => Atom.to_string(sort_by),
      "sort_direction" => Atom.to_string(sort_direction)
    }

    search_form = to_form(filters, as: :filters)

    case live_action do
      :edit ->
        handle_edit_params(params, socket, query_params)

      :new ->
        handle_new_params(socket, query_params)

      _ ->
        context = %{
          filters: filters,
          search_form: search_form,
          page_number: page_number,
          sort_by: sort_by,
          sort_direction: sort_direction,
          query_params: query_params
        }

        handle_index_params(socket, context)
    end
  end

  defp handle_edit_params(params, socket, query_params) do
    case decrypt_id(params["id"]) do
      {:ok, id} ->
        doctor = MedicalDoctorsNomenclature.get_doctor_by_id(id)

        changeset =
          MedicalDoctorsNomenclature.change_doctor(doctor, %{}, socket.assigns.current_user)

        current_filters = socket.assigns.filters || %{}

        return_params = %{
          "page" => to_string(query_params["page"]),
          "sort_by" => query_params["sort_by"],
          "sort_direction" => query_params["sort_direction"],
          "search_full_name" => Map.get(current_filters, "search_full_name", ""),
          "search_inserted_by" => Map.get(current_filters, "search_inserted_by", ""),
          "search_updated_by" => Map.get(current_filters, "search_updated_by", "")
        }

        {:noreply,
         socket
         |> assign(:modal_title, "Edit Doctor")
         |> assign(:doctor, doctor)
         |> assign(:changeset, changeset)
         |> assign(:patch_return_to, ~p"/backoffice/nomenclature/doctors?#{return_params}")
         |> assign(:query_params, query_params)}

      {:error, :invalid} ->
        {:noreply,
         socket
         |> put_flash(:error, gettext("Something went wrong. Please try again."))
         |> push_patch(to: ~p"/backoffice/nomenclature/doctors")}
    end
  end

  defp handle_new_params(socket, query_params) do
    changeset =
      MedicalDoctorsNomenclature.change_doctor(%MedicalDoctor{}, %{}, socket.assigns.current_user)

    current_filters = socket.assigns.filters || %{}

    return_params = %{
      "page" => to_string(query_params["page"]),
      "sort_by" => query_params["sort_by"],
      "sort_direction" => query_params["sort_direction"],
      "search_full_name" => Map.get(current_filters, "search_full_name", ""),
      "search_inserted_by" => Map.get(current_filters, "search_inserted_by", ""),
      "search_updated_by" => Map.get(current_filters, "search_updated_by", "")
    }

    {:noreply,
     socket
     |> assign(:modal_title, "Add Doctor")
     |> assign(:doctor, %MedicalDoctor{})
     |> assign(:changeset, changeset)
     |> assign(:patch_return_to, ~p"/backoffice/nomenclature/doctors?#{return_params}")
     |> assign(:query_params, query_params)}
  end

  defp handle_index_params(socket, context) do
    page = MedicalDoctorsNomenclature.list_doctors(context.query_params)

    {:noreply,
     socket
     |> assign(:page, page)
     |> assign(:sort_by, context.sort_by)
     |> assign(:sort_direction, context.sort_direction)
     |> assign(:filters, context.filters)
     |> assign(:search_form, context.search_form)
     |> assign(:actions, actions())
     |> assign(:query_params, context.query_params)}
  end

  defp assign_new_session_values(socket, session) do
    assign_new(socket, :current_user, fn -> Map.get(session, "current_user") end)
  end

  defp actions do
    [
      %{
        component: fn assigns ->
          page =
            Map.get(assigns, :page_number) ||
              (assigns[:page] && Map.get(assigns[:page], :page_number)) || 1

          encrypted_id = encrypt_id(assigns.row.id)

          edit_path =
            ~p"/backoffice/nomenclature/doctors?page=#{page}&action=edit&id=#{encrypted_id}"

          assigns = assign(assigns, :edit_path, edit_path)

          ~H"""
          <.link patch={@edit_path} class="text-blue-600 hover:text-blue-800" title={gettext("Edit")}>
            <.icon name="hero-pencil-solid" class="w-4 h-4" />
          </.link>
          """
        end
      }
    ]
  end

  defp safe_to_existing_atom(str, fallback) do
    allowed = ~w(full_name valid_from inserted_by updated_by)a

    if str in Enum.map(allowed, &Atom.to_string/1) do
      String.to_existing_atom(str)
    else
      fallback
    end
  end

  @impl true
  def handle_info({ModalFormComponent, {:saved, _doctor}}, socket) do
    current_filters = socket.assigns.filters || %{}

    page =
      MedicalDoctorsNomenclature.list_doctors(%{
        "page" => socket.assigns.page.page_number,
        "sort_by" => Atom.to_string(socket.assigns.sort_by),
        "sort_direction" => Atom.to_string(socket.assigns.sort_direction),
        "search_full_name" => Map.get(current_filters, "search_full_name", ""),
        "search_inserted_by" => Map.get(current_filters, "search_inserted_by", ""),
        "search_updated_by" => Map.get(current_filters, "search_updated_by", "")
      })

    {:noreply,
     socket
     |> assign(:page, page)
     |> push_patch(to: socket.assigns.patch_return_to)}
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
           worker: HospitalManager.Workers.MedicalDoctorsImportWorker,
           pubsub_topic: @pubsub_topic,
           resource_label: "Doctors"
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
  def handle_info({:xml_import_done, data}, socket) do
    {:ok, count, _errors} = HospitalManager.MedicalDoctorsNomenclature.upsert_doctors(data)

    socket =
      load_page(socket)
      |> put_flash(:info, "Successfully imported #{count} doctors.")
      |> assign(:import_modal, false)
      |> assign(:import_processing, false)
      |> assign(:background_import_active, false)

    send(self(), :clear_flash)
    {:noreply, socket}
  end

  @impl true
  def handle_info(:clear_flash, socket) do
    Process.send_after(self(), :clear_flash, 4000)
    {:noreply, assign(socket, flash: %{})}
  end

  @impl true
  def handle_info({:xml_import_error, _reason}, socket) do
    {:noreply, socket |> put_flash(:error, "Doctors XML import failed.")}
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
      |> reload_doctors_page()

    {:noreply, socket}
  end

  defp load_page(socket) do
    filters = socket.assigns.filters || %{}
    sf = Map.get(filters, "search_full_name", "")
    sib = Map.get(filters, "search_inserted_by", "")
    sub = Map.get(filters, "search_updated_by", "")
    pn = (socket.assigns.page && socket.assigns.page.page_number) || 1
    sort_by = socket.assigns[:sort_by] || :full_name
    sort_direction = socket.assigns[:sort_direction] || :asc

    page =
      MedicalDoctorsNomenclature.list_doctors(%{
        "page" => to_string(pn),
        "page_size" => "15",
        "search_full_name" => sf,
        "search_inserted_by" => sib,
        "search_updated_by" => sub,
        "sort_by" => to_string(sort_by),
        "sort_direction" => to_string(sort_direction)
      })

    columns = columns()
    actions = actions()

    query_params = %{
      "search_full_name" => sf,
      "search_inserted_by" => sib,
      "search_updated_by" => sub,
      "sort_by" => to_string(sort_by),
      "sort_direction" => to_string(sort_direction)
    }

    socket
    |> assign(:page, page)
    |> assign(:columns, columns)
    |> assign(:actions, actions)
    |> assign(:row_id, fn r -> "doctor-#{r.id}" end)
    |> assign(:show_row_number, true)
    |> assign(:current_path, ~p"/backoffice/nomenclature/doctors")
    |> assign(:query_params, query_params)
  end

  defp reload_doctors_page(socket) do
    filters = socket.assigns.filters || %{}

    page =
      HospitalManager.MedicalDoctorsNomenclature.list_doctors(%{
        "page" => socket.assigns.page.page_number,
        "sort_by" => Atom.to_string(socket.assigns.sort_by),
        "sort_direction" => Atom.to_string(socket.assigns.sort_direction),
        "search_full_name" => Map.get(filters, "search_full_name", ""),
        "search_inserted_by" => Map.get(filters, "search_inserted_by", ""),
        "search_updated_by" => Map.get(filters, "search_updated_by", "")
      })

    assign(socket, :page, page)
  end

  defp columns do
    [
      %{
        header: gettext("Full Name"),
        field: :full_name,
        component: fn assigns -> ~H"{@row.full_name}" end
      },
      %{
        header: gettext("Valid From"),
        field: :valid_from,
        component: fn assigns -> ~H"{@row.valid_from}" end
      }
    ]
  end
end
