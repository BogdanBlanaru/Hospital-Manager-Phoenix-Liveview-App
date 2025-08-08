defmodule HospitalManagerWeb.SpecialitiesLive.SpecialitiesNomenclature.Index do
  use HospitalManagerWeb, :live_view
  import Ecto.Query, warn: false
  import HospitalManagerWeb.CoreComponents
  import HospitalManager.Utils.LiveViewHelpers

  alias HospitalManager.ImportHandler
  alias HospitalManager.Nomenclature.Speciality
  alias HospitalManager.SpecialitiesNomenclature
  alias HospitalManager.Utils.BreadcrumbHelper
  alias HospitalManager.Workers.SpecialitiesImportWorker
  alias HospitalManagerWeb.Live.Components.ModalFormComponent

  @moduledoc """
  LiveView for managing the Specialities nomenclature in the Hospital Manager backoffice.

  This module provides a robust, user-friendly CRUD and XML import interface for specialities, matching the features and UI/UX of the drugs nomenclature system. It leverages Phoenix LiveView for real-time updates, dynamic filtering, sorting, and pagination, and integrates with Oban for background XML import jobs.

  Features:
  - List, filter, sort, and paginate specialities in a data grid
  - Add, edit, and delete specialities using a generic modal form component
  - Import specialities from XML files with progress feedback and error handling
  - Real-time, multi-field filtering and dynamic filter bar
  - Consistent, modern UI/UX with i18n support via Gettext
  - Handles background import status updates via PubSub

  Intended for use in the backoffice admin interface. See the drugs nomenclature LiveView for a parallel implementation and UI patterns.
  """

  @per_page 15
  @upload_ref :specialities_xml_upload
  # 1 GB
  @max_file_size_bytes 1_000 * 1_024 * 1_024
  @pubsub_topic "oban_import_status_specialities"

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
      |> assign(:current_path, "/backoffice/nomenclature/specialities")
      |> assign(:query_params, %{})
      |> assign(:filters_config, filters)
      |> assign(:search_form, search_form)
      |> assign(:on_clear_path, "/backoffice/nomenclature/specialities")
      |> assign(:on_clear_event, "clear_search")
      |> assign(:modal_action, nil)
      |> assign(:modal_speciality, nil)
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
              worker: SpecialitiesImportWorker,
              pubsub_topic: @pubsub_topic,
              resource_label: "Specialities"
            )

          {:noreply, updated_socket}
      end
    end
  end

  @impl true
  def handle_event("close_modal", _params, socket) do
    {:noreply, assign(socket, modal_action: nil, modal_speciality: nil, modal_changeset: nil)}
  end

  @impl true
  def handle_event("clear_search", _params, socket) do
    {:noreply, push_patch(socket, to: ~p"/backoffice/nomenclature/specialities")}
  end

  @impl true
  def handle_event("validate_upload", _params, socket) do
    {:noreply, socket}
  end

  @impl true
  def handle_event("sort", %{"field" => field}, socket) do
    sort_by = String.to_existing_atom(field)

    sort_direction =
      if socket.assigns.sort_by == sort_by do
        if socket.assigns.sort_direction == :asc, do: :desc, else: :asc
      else
        :asc
      end

    socket =
      socket
      |> assign(:sort_by, sort_by)
      |> assign(:sort_direction, sort_direction)
      |> load_page()

    {:noreply, socket}
  end

  @impl true
  def handle_event("search", %{"filters" => filters}, socket) do
    socket =
      socket
      |> assign(:filters, filters)
      |> assign(:page_number, 1)
      |> load_page()

    {:noreply, socket}
  end

  def handle_event("search", params, socket) do
    filters = %{
      "search_code" =>
        Map.get(params, "search_code") || Map.get(params, "filters", %{})["search_code"] || "",
      "search_name" =>
        Map.get(params, "search_name") || Map.get(params, "filters", %{})["search_name"] || "",
      "search_inserted_by" =>
        Map.get(params, "search_inserted_by") ||
          Map.get(params, "filters", %{})["search_inserted_by"] || "",
      "search_updated_by" =>
        Map.get(params, "search_updated_by") ||
          Map.get(params, "filters", %{})["search_updated_by"] || ""
    }

    search_form = to_form(filters, as: :filters)

    socket =
      socket
      |> assign(:filters, filters)
      |> assign(:search_form, search_form)
      |> assign(:page_number, 1)
      |> load_page()

    {:noreply, socket}
  end

  @impl true
  def handle_info(
        {:prepare_oban_job_with_copied_file, copied_file_path, original_filename},
        socket
      ) do
    case ImportHandler.enqueue_oban_job(
           socket,
           copied_file_path,
           original_filename,
           worker: SpecialitiesImportWorker,
           pubsub_topic: @pubsub_topic,
           resource_label: "Specialities"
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
    SpecialitiesNomenclature.upsert_specialities(data)
    {:noreply, load_page(socket)}
  end

  @impl true
  def handle_info({:xml_import_error, _reason}, socket) do
    {:noreply, socket}
  end

  @impl true
  def handle_info(
        {HospitalManagerWeb.Live.Components.ModalFormComponent, {:saved, _item}},
        socket
      ) do
    current_filters = socket.assigns.filters || %{}
    current_page = socket.assigns.page_number || 1

    query_params = %{
      "search_code" => Map.get(current_filters, "search_code", ""),
      "search_name" => Map.get(current_filters, "search_name", ""),
      "search_inserted_by" => Map.get(current_filters, "search_inserted_by", ""),
      "search_updated_by" => Map.get(current_filters, "search_updated_by", ""),
      "sort_by" => Atom.to_string(socket.assigns.sort_by),
      "sort_direction" => Atom.to_string(socket.assigns.sort_direction),
      "page" => to_string(current_page)
    }

    {:noreply, push_patch(socket, to: ~p"/backoffice/nomenclature/specialities?#{query_params}")}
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
      |> load_page()

    {:noreply, socket}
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

    page_number = Map.get(params, "page", "1") |> String.to_integer()
    sort_by = Map.get(params, "sort_by", "code") |> String.to_atom()
    sort_direction = if Map.get(params, "sort_direction") == "desc", do: :desc, else: :asc

    filters = %{
      "search_code" => Map.get(params, "search_code", ""),
      "search_name" => Map.get(params, "search_name", ""),
      "search_inserted_by" => Map.get(params, "search_inserted_by", ""),
      "search_updated_by" => Map.get(params, "search_updated_by", "")
    }

    search_form = to_form(filters, as: :filters)

    query_params = %{
      "search_code" => filters["search_code"],
      "search_name" => filters["search_name"],
      "search_inserted_by" => filters["search_inserted_by"],
      "search_updated_by" => filters["search_updated_by"],
      "sort_by" => Atom.to_string(sort_by),
      "sort_direction" => Atom.to_string(sort_direction)
    }

    {modal_action, modal_speciality, modal_changeset} = resolve_modal_state(params, socket)

    socket = handle_invalid_id_error(params, socket)

    socket =
      socket
      |> assign(:page_number, page_number)
      |> assign(:sort_by, sort_by)
      |> assign(:sort_direction, sort_direction)
      |> assign(:filters, filters)
      |> assign(:search_form, search_form)
      |> assign(:query_params, query_params)
      |> assign(:modal_action, modal_action)
      |> assign(:modal_speciality, modal_speciality)
      |> assign(:modal_changeset, modal_changeset)
      |> load_page()

    {:noreply, socket}
  end

  defp load_page(socket) do
    filters = socket.assigns.filters || %{}
    sc = Map.get(filters, "search_code", "")
    sn = Map.get(filters, "search_name", "")
    sib = Map.get(filters, "search_inserted_by", "")
    sub = Map.get(filters, "search_updated_by", "")
    pn = socket.assigns.page_number
    sort_by = socket.assigns[:sort_by] || :code
    sort_direction = socket.assigns[:sort_direction] || :asc

    page =
      SpecialitiesNomenclature.list_specialities(%{
        "page" => to_string(pn),
        "page_size" => to_string(@per_page),
        "search_code" => sc,
        "search_name" => sn,
        "search_inserted_by" => sib,
        "search_updated_by" => sub,
        "sort_by" => to_string(sort_by),
        "sort_direction" => to_string(sort_direction)
      })

    columns = [
      %{header: gettext("Code"), field: :code, component: fn %{row: r} -> r.code end},
      %{header: gettext("Name"), field: :name, component: fn %{row: r} -> r.name end},
      %{
        header: gettext("Valid From"),
        field: :valid_from,
        component: fn %{row: r} -> Date.to_string(r.valid_from) end
      }
    ]

    actions = [
      %{
        component: fn assigns ->
          current_page = socket.assigns.page_number || 1
          current_filters = socket.assigns.filters || %{}

          encrypted_id = encrypt_id(assigns.row.id)

          edit_params = %{
            "page" => to_string(current_page),
            "action" => "edit",
            "id" => encrypted_id,
            "search_code" => Map.get(current_filters, "search_code", ""),
            "search_name" => Map.get(current_filters, "search_name", ""),
            "search_inserted_by" => Map.get(current_filters, "search_inserted_by", ""),
            "search_updated_by" => Map.get(current_filters, "search_updated_by", ""),
            "sort_by" => Atom.to_string(socket.assigns.sort_by),
            "sort_direction" => Atom.to_string(socket.assigns.sort_direction)
          }

          edit_path = ~p"/backoffice/nomenclature/specialities?#{edit_params}"

          assigns = assign(assigns, :edit_path, edit_path)

          ~H"""
          <.link patch={@edit_path} class="text-blue-600 hover:text-blue-800" title={gettext("Edit")}>
            <.icon name="hero-pencil-solid" class="w-4 h-4" />
          </.link>
          """
        end
      }
    ]

    query_params = %{
      "search_code" => sc,
      "search_name" => sn,
      "search_inserted_by" => sib,
      "search_updated_by" => sub,
      "sort_by" => to_string(sort_by),
      "sort_direction" => to_string(sort_direction)
    }

    socket
    |> assign(:rows, page.entries)
    |> assign(:page, page)
    |> assign(:total_pages, page.total_pages)
    |> assign(:columns, columns)
    |> assign(:actions, actions)
    |> assign(:row_id, fn r -> "speciality-#{r.id}" end)
    |> assign(:show_row_number, true)
    |> assign(:current_path, "/backoffice/nomenclature/specialities")
    |> assign(:query_params, query_params)
  end

  defp handle_edit_action(encrypted_id, socket) when not is_nil(encrypted_id) do
    {:ok, id} = decrypt_id(encrypted_id)
    spec = SpecialitiesNomenclature.get_speciality_by_id(id)

    {:edit, spec,
     SpecialitiesNomenclature.change_speciality(spec, %{}, socket.assigns.current_user)}
  end

  defp handle_invalid_id_error(%{"action" => "edit", "id" => encrypted_id}, socket)
       when not is_nil(encrypted_id) do
    case decrypt_id(encrypted_id) do
      {:error, :invalid} ->
        socket
        |> put_flash(:error, gettext("Something went wrong. Please try again."))
        |> assign(:modal_action, nil)
        |> assign(:modal_speciality, nil)
        |> assign(:modal_changeset, nil)

      _ ->
        socket
    end
  end

  defp handle_invalid_id_error(_, socket), do: socket

  defp resolve_modal_state(%{"action" => "new"}, socket) do
    spec = %Speciality{}

    {:new, spec,
     SpecialitiesNomenclature.change_speciality(spec, %{}, socket.assigns.current_user)}
  end

  defp resolve_modal_state(%{"action" => "edit", "id" => encrypted_id}, socket) do
    handle_edit_action(encrypted_id, socket)
  end

  defp resolve_modal_state(_, _socket), do: {nil, nil, nil}
end
