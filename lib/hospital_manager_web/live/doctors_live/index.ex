defmodule HospitalManagerWeb.DoctorsLive.Index do
  use HospitalManagerWeb, :live_view
  require Logger

  alias HospitalManager.Doctors
  alias HospitalManager.Doctors.Doctor
  alias HospitalManager.MedicalDoctorsNomenclature
  alias HospitalManager.SpecialitiesNomenclature
  alias HospitalManager.Utils.BreadcrumbHelper
  alias HospitalManager.Utils.LiveViewHelpers
  alias HospitalManagerWeb.Live.Components.ModalFormComponent
  alias Phoenix.HTML.FormData

  @default_page_size 15

  @impl true
  def mount(params, session, socket) do
    socket =
      socket
      |> BreadcrumbHelper.assign_breadcrumbs(__MODULE__, :index, params)
      |> assign_new_session_values(session)
      |> assign(
        page_title: gettext("Hospital Employed Doctors"),
        live_action: :index,
        show_modal: false,
        modal_title: gettext("Add Doctor"),
        sort_by: "inserted_at",
        sort_direction: :desc,
        show_row_number: true,
        current_path: "/backoffice/doctors",
        query_params: %{},
        changeset: Doctors.change_doctor(%Doctor{}),
        doctor: %Doctor{},
        patch_return_to: "/backoffice/doctors",
        manual_form_data: %{"full_name" => "", "stencil" => ""},
        page_title: gettext("Doctors"),
        show_row_number: false,
        show_selection_popup: false,
        selected_doctors: [],
        doctors_search_query: "",
        doctors_search_results: [],
        speciality_search_results: []
      )

    {:ok, socket, temporary_assigns: [doctors: [], page: nil]}
  end

  @impl true
  def handle_params(params, url, socket) do
    socket =
      BreadcrumbHelper.assign_breadcrumbs(
        socket,
        __MODULE__,
        socket.assigns.live_action,
        params
      )

    {sort_by, sort_direction} = get_sort_params(params)
    page = get_page_param(params)
    search_params = extract_search_params_from_url(params)

    query_params_for_pagination =
      Map.merge(search_params, %{
        "sort_by" => sort_by,
        "sort_direction" => Atom.to_string(sort_direction)
      })

    socket =
      socket
      |> assign(sort_by: sort_by, sort_direction: sort_direction)
      |> assign(current_path: URI.parse(url).path)
      |> assign_search_form(search_params)
      |> assign_doctors(search_params, page)
      |> assign_patch_return_to(params)
      |> assign_columns_and_actions()
      |> assign(query_params: query_params_for_pagination)
      |> set_modal_state_from_params(params)

    {:noreply, socket}
  end

  @impl true
  def handle_event("show_multiple_add_modal", _params, socket) do
    socket =
      socket
      |> assign(
        live_action: :multiple_add,
        modal_title: gettext("Add Multiple Doctors"),
        show_selection_popup: true,
        selected_doctors: [],
        doctors_search_query: "",
        doctors_search_results: []
      )

    {:noreply, socket}
  end

  @impl true
  def handle_event("close_popup", _params, socket) do
    {:noreply, assign(socket, show_selection_popup: false)}
  end

  @impl true
  def handle_event("save_manual_doctor", _params, socket) do
    %{
      manual_form_data: form_data,
      selected_speciality: selected_speciality,
      current_user: current_user
    } = socket.assigns

    full_name = form_data["full_name"] || ""
    stencil = form_data["stencil"] || ""

    case {String.trim(full_name), String.trim(stencil), selected_speciality} do
      {"", _, _} ->
        {:noreply, put_flash(socket, :error, gettext("Full name is required"))}

      {_, "", _} ->
        {:noreply, put_flash(socket, :error, gettext("Stencil is required"))}

      {_, _, nil} ->
        {:noreply, put_flash(socket, :error, gettext("Speciality selection is required"))}

      {full_name, stencil, speciality} ->
        case Doctors.create_doctor_with_existing_speciality(
               full_name,
               stencil,
               speciality.id,
               current_user
             ) do
          {:ok, _doctor} ->
            socket = put_flash(socket, :info, gettext("Doctor created successfully."))
            {:noreply, push_patch(socket, to: socket.assigns.patch_return_to)}

          {:error, _changeset} ->
            {:noreply,
             put_flash(
               socket,
               :error,
               gettext("Failed to create doctor. Please check your input.")
             )}
        end
    end
  end

  @impl true
  def handle_event("save_doctor", _params, socket) do
    %{
      selected_doctor: selected_doctor,
      selected_speciality: selected_speciality,
      current_user: current_user,
      live_action: live_action,
      doctor: doctor
    } = socket.assigns

    doctor_params = %{
      "medical_doctor_id" => selected_doctor.id,
      "speciality_id" => selected_speciality.id
    }

    result =
      case live_action do
        :edit ->
          Doctors.update_doctor(doctor, doctor_params, current_user)

        _ ->
          Doctors.create_doctor(doctor_params, current_user)
      end

    case result do
      {:ok, _doctor} ->
        message =
          if live_action == :edit,
            do: gettext("Doctor updated successfully."),
            else: gettext("Doctor saved successfully.")

        socket = put_flash(socket, :info, message)
        {:noreply, push_patch(socket, to: socket.assigns.patch_return_to)}

      {:error, changeset} ->
        {:noreply, assign(socket, :changeset, changeset)}
    end
  end

  @impl true
  def handle_event("show_add_modal", _params, socket) do
    {:noreply,
     socket
     |> assign(:show_modal, true)
     |> assign(:live_action, :new)
     |> assign(:modal_title, gettext("Add Doctor"))
     |> assign(:doctor_selected, false)
     |> assign(:selected_doctor, nil)
     |> assign(:selected_speciality, nil)
     |> assign(:doctor_search_results, [])
     |> assign(:speciality_search_results, [])
     |> assign(:changeset, Doctors.change_doctor(%Doctor{}))
     |> assign(:doctor, %Doctor{})}
  end

  @impl true
  def handle_event("show_manual_add_modal", _params, socket) do
    {:noreply,
     socket
     |> assign(:show_modal, true)
     |> assign(:live_action, :manual)
     |> assign(:modal_title, gettext("Add Doctor Manually"))
     |> assign(:changeset, Doctors.change_doctor_manual())
     |> assign(:doctor, %{})
     |> assign(:selected_speciality, nil)
     |> assign(:speciality_search_results, [])
     |> assign(:manual_form_data, %{"full_name" => "", "stencil" => ""})}
  end

  @impl true
  def handle_event("hide_modal", _params, socket) do
    if socket.assigns.live_action == :edit do
      {:noreply, push_patch(socket, to: socket.assigns.patch_return_to)}
    else
      {:noreply, hide_and_reset_modal(socket)}
    end
  end

  @impl true
  def handle_event("search_doctor", %{"query" => query}, socket) do
    results =
      if String.trim(query) == "" do
        []
      else
        search_params = %{
          "search_full_name" => query,
          "page_size" => @default_page_size,
          "sort_by" => "name",
          "sort_direction" => :asc
        }

        MedicalDoctorsNomenclature.list_doctors(search_params).entries
      end

    {:noreply, assign(socket, :doctor_search_results, results)}
  end

  @impl true
  def handle_event("select_doctor", %{"id" => id}, socket) do
    doctor = MedicalDoctorsNomenclature.get_doctor_by_id(id)
    changeset = Doctors.change_doctor(%Doctor{medical_doctor_id: doctor.id})

    {:noreply,
     socket
     |> assign(:doctor_selected, true)
     |> assign(:selected_doctor, doctor)
     |> assign(:changeset, changeset)
     |> assign(:doctor, %Doctor{medical_doctor_id: doctor.id})}
  end

  @impl true
  def handle_event("select_speciality", %{"id" => id}, socket) do
    case SpecialitiesNomenclature.get_speciality_by_id(id) do
      nil ->
        {:noreply, assign(socket, :selected_speciality, nil)}

      speciality ->
        preserved_changeset = socket.assigns.changeset

        {:noreply,
         socket
         |> assign(:selected_speciality, speciality)
         |> assign(:changeset, preserved_changeset)
         |> assign(:speciality_search_results, [])}
    end
  end

  @impl true
  def handle_event("clear_selected_speciality", _params, socket) do
    {:noreply, assign(socket, selected_speciality: nil)}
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
    {:noreply, push_patch(socket, to: ~p"/backoffice/doctors")}
  end

  @impl true
  def handle_event("sort", %{"field" => field_str}, socket) do
    current_sort_by = socket.assigns.sort_by
    current_sort_dir = socket.assigns.sort_direction

    new_sort_dir =
      if current_sort_by == field_str do
        if current_sort_dir == :asc, do: :desc, else: :asc
      else
        :asc
      end

    search_form = socket.assigns.search_form
    current_search_params = if search_form, do: search_form.params, else: %{}

    current_page =
      case socket.assigns.page do
        %{page_number: page_num} -> to_string(page_num)
        _ -> "1"
      end

    all_params =
      current_search_params
      |> Map.merge(%{
        "sort_by" => field_str,
        "sort_direction" => Atom.to_string(new_sort_dir),
        "page" => current_page
      })

    {:noreply, push_patch(socket, to: ~p"/backoffice/doctors?#{all_params}")}
  end

  @impl true
  def handle_event("delete", %{"id" => encrypted_id}, socket) do
    case LiveViewHelpers.decrypt_id(encrypted_id) do
      {:ok, id} ->
        doctor = Doctors.get_doctor!(id)
        {:ok, _} = Doctors.soft_delete_doctor(doctor, socket.assigns.current_user)

        page = get_page_param(socket.assigns)
        search_form = socket.assigns.search_form
        search_params = if search_form, do: search_form.params, else: %{}

        context_params =
          Map.merge(search_params, %{
            "page" => page,
            "page_size" => @default_page_size,
            "sort_by" => socket.assigns.sort_by,
            "sort_direction" => Atom.to_string(socket.assigns.sort_direction)
          })

        paginated_result = Doctors.list_doctors_with_preloads(context_params)

        socket = put_flash(socket, :info, gettext("Doctor removed from employment successfully."))

        {:noreply, assign(socket, doctors: paginated_result.entries, page: paginated_result)}

      {:error, :invalid} ->
        socket = put_flash(socket, :error, gettext("Something went wrong. Please try again."))
        {:noreply, socket}
    end
  end

  @impl true
  def handle_event("clear_selected_doctor", _params, socket) do
    {:noreply,
     socket
     |> assign(:doctor_selected, false)
     |> assign(:selected_doctor, nil)
     |> assign(:doctor_search_results, [])}
  end

  @impl true
  def handle_event("search_speciality", params, socket) do
    query = extract_speciality_query(params)
    results = search_specialities_if_query_present(query)

    {:noreply, assign(socket, :speciality_search_results, results)}
  end

  def handle_info({HospitalManagerWeb.Live.Components.SelectionPopUp, :close_popup}, socket) do
    {:noreply, assign(socket, show_selection_popup: false)}
  end

  @impl true
  def handle_info(
        {HospitalManagerWeb.Live.Components.ModalFormComponent, {:saved, _item}},
        socket
      ) do
    socket = put_flash(socket, :info, gettext("Doctor created successfully."))
    {:noreply, push_patch(socket, to: socket.assigns.patch_return_to)}
  end

  @impl true
  def handle_info({:update_manual_form_data, params}, socket) do
    {:noreply, assign(socket, :manual_form_data, params)}
  end

  @impl true
  def handle_info(
        {HospitalManagerWeb.Live.Components.SelectionPopUp, {:items_selected, selected_doctors}},
        socket
      ) do
    successful_inserts =
      Enum.reduce(selected_doctors, 0, fn doctor, acc ->
        doctor_attrs = %{
          "medical_doctor_id" => doctor.id
        }

        case Doctors.create_doctor(doctor_attrs, socket.assigns.current_user) do
          {:ok, _new_doctor_entry} ->
            acc + 1

          {:error, changeset} ->
            Logger.error("Failed to insert doctor (multiple add): #{inspect(changeset.errors)}")
            acc
        end
      end)

    current_query_params = Map.get(socket.assigns, :query_params, %{})
    page_num = get_page_param(current_query_params)

    context_params =
      current_query_params
      |> Map.put("page", page_num)
      |> Map.put("page_size", @default_page_size)
      |> Map.put("sort_by", Map.get(current_query_params, "sort_by", socket.assigns.sort_by))
      |> Map.put(
        "sort_direction",
        Map.get(
          current_query_params,
          "sort_direction",
          Atom.to_string(socket.assigns.sort_direction)
        )
      )

    paginated_result = Doctors.list_doctors_with_preloads(context_params)

    flash_message =
      if successful_inserts > 0 do
        gettext("Successfully added %{count} doctor(s).", count: successful_inserts)
      end

    {:noreply,
     socket
     |> assign(show_selection_popup: false)
     |> assign(doctors: paginated_result.entries)
     |> assign(page: paginated_result)
     |> put_flash(:info, flash_message)}
  end

  defp extract_speciality_query(params) do
    query_keys = [
      "speciality_query",
      "speciality_search_query",
      "value"
    ]

    nested_query_keys = [
      {"speciality_search", "query"}
    ]

    query = find_query_in_direct_keys(params, query_keys)

    if query == "", do: find_query_in_nested_keys(params, nested_query_keys), else: query
  end

  defp find_query_in_direct_keys(params, keys) do
    Enum.find_value(keys, "", fn key ->
      case params[key] do
        q when is_binary(q) -> q
        _ -> nil
      end
    end)
  end

  defp find_query_in_nested_keys(params, nested_keys) do
    Enum.find_value(nested_keys, "", fn {parent_key, child_key} ->
      case params[parent_key] do
        %{^child_key => q} when is_binary(q) -> q
        q when is_binary(q) -> q
        _ -> nil
      end
    end)
  end

  defp search_specialities_if_query_present(query) do
    trimmed_query = String.trim(query)

    if trimmed_query != "" do
      page =
        SpecialitiesNomenclature.list_specialities(%{
          "search_name" => trimmed_query,
          "page_size" => 20
        })

      page.entries
    else
      []
    end
  end

  # --- Helper Functions ---

  defp assign_columns_and_actions(socket) do
    return_path = socket.assigns.patch_return_to

    columns = [
      %{
        header: gettext("Full Name"),
        component: &__MODULE__.doctor_name_cell/1,
        key: :full_name,
        field: :full_name
      },
      %{
        header: gettext("Stencil"),
        component: &__MODULE__.doctor_stencil_cell/1,
        key: :stencil,
        field: :stencil
      },
      %{
        header: gettext("Speciality Code"),
        component: &__MODULE__.speciality_code_cell/1,
        key: :speciality_code,
        field: :speciality_code
      },
      %{
        header: gettext("Speciality Name"),
        component: &__MODULE__.speciality_name_cell/1,
        key: :speciality_name,
        field: :speciality_name
      }
    ]

    actions = [
      %{
        component: fn assigns ->
          encrypted_id = LiveViewHelpers.encrypt_id(assigns.row.id)
          separator = if String.contains?(return_path, "?"), do: "&", else: "?"
          edit_path = "#{return_path}#{separator}action=edit&id=#{encrypted_id}"
          assigns = assign(assigns, :edit_path, edit_path)

          ~H"""
          <.link patch={@edit_path} class="text-blue-600 hover:text-blue-800" title={gettext("Edit")}>
            <.icon name="hero-pencil-solid" class="w-4 h-4" />
          </.link>
          """
        end
      },
      %{
        component: fn assigns ->
          encrypted_id = LiveViewHelpers.encrypt_id(assigns.row.id)

          assigns = assign(assigns, :encrypted_id, encrypted_id)

          ~H"""
          <button
            phx-click="delete"
            phx-value-id={@encrypted_id}
            data-confirm={gettext("Are you sure you want to delete this doctor?")}
            class="text-red-600 hover:text-red-800"
            title={gettext("Delete")}
          >
            <.icon name="hero-trash-solid" class="w-4 h-4" />
          </button>
          """
        end
      }
    ]

    filters = [
      %{
        label: gettext("Full Name"),
        field: :search_full_name,
        placeholder: gettext("Search full name...")
      },
      %{
        label: gettext("Speciality Code"),
        field: :search_speciality_code,
        placeholder: gettext("Search speciality code...")
      },
      %{
        label: gettext("Speciality Name"),
        field: :search_speciality_name,
        placeholder: gettext("Search speciality name...")
      }
    ]

    assign(socket, columns: columns, actions: actions, filters: filters)
  end

  defp do_search(socket, search_params) do
    cleaned_params =
      search_params
      |> Enum.filter(fn {k, v} ->
        is_binary(k) and String.starts_with?(k, "search_") and v != ""
      end)
      |> Map.new()

    all_params =
      Map.merge(cleaned_params, %{
        "sort_by" => socket.assigns.sort_by,
        "sort_direction" => Atom.to_string(socket.assigns.sort_direction)
      })

    {:noreply, push_patch(socket, to: ~p"/backoffice/doctors?#{all_params}")}
  end

  defp assign_doctors(socket, params, page) do
    context_params =
      Map.merge(params, %{
        "page" => page,
        "page_size" => @default_page_size,
        "sort_by" => socket.assigns.sort_by,
        "sort_direction" => socket.assigns.sort_direction
      })

    paginated_result = Doctors.list_doctors_with_preloads(context_params)
    assign(socket, doctors: paginated_result.entries, page: paginated_result)
  end

  defp get_sort_params(params) do
    sort_by = params["sort_by"] || "inserted_at"
    sort_direction_str = params["sort_direction"] || "desc"
    sort_direction = if sort_direction_str == "desc", do: :desc, else: :asc
    {sort_by, sort_direction}
  end

  defp assign_search_form(socket, params) do
    fields_with_types = %{
      search_full_name: :string,
      search_speciality_code: :string,
      search_speciality_name: :string,
      search_inserted_by: :string,
      search_updated_by: :string
    }

    atom_keyed_params =
      fields_with_types
      |> Map.keys()
      |> Enum.reduce(%{}, fn field, acc ->
        string_key = Atom.to_string(field)
        value = Map.get(params, string_key, "")
        Map.put(acc, field, value)
      end)

    changeset =
      Ecto.Changeset.cast(
        {%{}, fields_with_types},
        atom_keyed_params,
        Map.keys(fields_with_types)
      )

    assign(socket, :search_form, FormData.to_form(changeset, as: :search))
  end

  defp extract_search_params_from_url(params) do
    params
    |> Enum.filter(fn {k, v} -> String.starts_with?(k, "search_") && v != "" end)
    |> Map.new()
  end

  defp assign_new_session_values(socket, session) do
    assign_new(socket, :current_user, fn -> Map.get(session, "current_user") end)
  end

  defp assign_patch_return_to(socket, all_url_params) do
    current_page =
      case socket.assigns.page do
        %{page_number: page_num} -> page_num
        _ -> 1
      end

    page_param = %{"page" => to_string(current_page)}

    sort_params = %{
      "sort_by" => socket.assigns.sort_by,
      "sort_direction" => Atom.to_string(socket.assigns.sort_direction)
    }

    clean_query_params = Map.drop(all_url_params, ["action", "id"])

    all_params =
      clean_query_params
      |> Map.merge(page_param)
      |> Map.merge(sort_params)

    patch_return_to = ~p"/backoffice/doctors?#{all_params}"
    assign(socket, :patch_return_to, patch_return_to)
  end

  defp set_modal_state_from_params(socket, %{"action" => "edit", "id" => encrypted_id}) do
    case LiveViewHelpers.decrypt_id(encrypted_id) do
      {:ok, id} ->
        case Doctors.get_doctor!(id) do
          %Doctor{} = doctor ->
            socket
            |> assign(
              live_action: :edit,
              modal_title: gettext("Edit Doctor"),
              show_modal: true,
              doctor_selected: true,
              selected_doctor: doctor.medical_doctor,
              selected_speciality: doctor.speciality,
              changeset: Doctors.change_doctor(doctor),
              doctor: doctor
            )

          _ ->
            socket
            |> put_flash(:error, gettext("Doctor not found."))
            |> hide_and_reset_modal()
        end

      {:error, :invalid} ->
        socket
        |> put_flash(:error, gettext("Something went wrong. Please try again."))
        |> hide_and_reset_modal()
    end
  end

  defp set_modal_state_from_params(socket, %{"action" => "new"}) do
    socket
    |> assign(
      live_action: :new,
      modal_title: gettext("Add Doctor"),
      show_modal: true,
      doctor: %Doctor{},
      changeset: Doctors.change_doctor(%Doctor{}),
      doctor_search_results: [],
      doctor_selected: false,
      selected_doctor: nil,
      selected_speciality: nil,
      speciality_search_results: []
    )
  end

  defp set_modal_state_from_params(socket, _params) do
    if socket.assigns.show_modal && socket.assigns.live_action not in [:new, :new_manual, :edit] do
      hide_and_reset_modal(socket)
    else
      socket
    end
  end

  defp hide_and_reset_modal(socket) do
    assign(socket,
      show_modal: false,
      live_action: :index,
      doctor: nil,
      changeset: nil,
      modal_title: nil,
      doctor_search_results: [],
      doctor_selected: false,
      selected_doctor: nil,
      selected_speciality: nil,
      speciality_search_results: []
    )
  end

  defp get_page_param(params) do
    page_value = Map.get(params, "page")
    page_value = if page_value, do: page_value, else: Map.get(params, :page, 1)

    case Integer.parse(to_string(page_value)) do
      {page, ""} when page > 0 -> page
      _ -> 1
    end
  end

  def doctor_name_cell(assigns) do
    name = if assigns.row.medical_doctor, do: assigns.row.medical_doctor.full_name, else: "-"
    assigns = Map.put(assigns, :name, name)
    ~H"<span>{@name}</span>"
  end

  def doctor_stencil_cell(assigns) do
    stencil = if assigns.row.medical_doctor, do: assigns.row.medical_doctor.stencil, else: "-"
    assigns = Map.put(assigns, :stencil, stencil)
    ~H"<span>{@stencil}</span>"
  end

  def speciality_code_cell(assigns) do
    code = if assigns.row.speciality, do: assigns.row.speciality.code, else: "-"
    assigns = Map.put(assigns, :code, code)
    ~H"<span>{@code}</span>"
  end

  def speciality_name_cell(assigns) do
    name = if assigns.row.speciality, do: assigns.row.speciality.name, else: "-"
    assigns = Map.put(assigns, :name, name)
    ~H"<span>{@name}</span>"
  end
end
