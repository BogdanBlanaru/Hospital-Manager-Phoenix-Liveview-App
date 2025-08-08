defmodule HospitalManagerWeb.Live.Patient.Index do
  @moduledoc """
  The Patients liveview.
  """

  use HospitalManagerWeb, :live_view
  import Ecto.Query, warn: false
  import HospitalManager.Utils.LiveViewHelpers

  alias HospitalManager.Accounts
  alias HospitalManager.Addresses.City
  alias HospitalManager.Addresses.County
  alias HospitalManager.Cache.InsuranceHousesCache
  alias HospitalManager.Patients
  alias HospitalManager.Patients.Patient
  alias HospitalManager.Repo
  alias HospitalManager.Utils.BreadcrumbHelper
  alias HospitalManager.Utils.UserUtils
  alias HospitalManagerWeb.Live.Components.ModalFormComponent
  alias Phoenix.HTML.FormData
  alias Phoenix.LiveView.JS

  @default_page_size 15

  @form_fields_with_types %{
    email: :string,
    first_name: :string,
    last_name: :string,
    pid: :string,
    birth_date: :date,
    gender: :string,
    county_id: :id,
    city_id: :id,
    insurance_house_id: :id,
    address: :string,
    phone: :string,
    ci_series: :string,
    ci_number: :string,
    cid: :string
  }

  @impl true
  def mount(params, session, socket) do
    insurance_houses =
      InsuranceHousesCache.fetch_insurance_houses()
      |> Enum.map(&{&1.name, &1.id})

    counties =
      County
      |> Repo.all()
      |> Enum.map(&{&1.name, &1.id})

    all_cities =
      City
      |> Repo.all()
      |> Repo.preload(:county)

    socket =
      socket
      |> BreadcrumbHelper.assign_breadcrumbs(__MODULE__, :index, params)
      |> assign_new_session_values(session)
      |> assign(
        modal_changeset: nil,
        page_title: gettext("Patients"),
        live_action: :index,
        patient: nil,
        changeset: nil,
        show_modal: false,
        modal_title: nil,
        show_row_number: true,
        current_path: ~p"/backoffice/patients",
        insurance_houses: insurance_houses,
        county_list: counties,
        all_cities: all_cities,
        filtered_cities: []
      )

    {:ok, socket, temporary_assigns: [patients: [], page: nil]}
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
      |> assign_patients(search_params, page)
      |> assign_patch_return_to(params)
      |> assign_columns_and_actions()
      |> assign(query_params: query_params_for_pagination)
      |> set_modal_state_from_params(params)
      |> assign_page_title()

    {:noreply, socket}
  end

  @spec add_error({atom(), {String.t(), keyword()}}, Ecto.Changeset.t()) :: Ecto.Changeset.t()
  defp add_error({field, {message, meta}}, changeset),
    do: Ecto.Changeset.add_error(changeset, field, message, meta)

  @impl true
  def handle_event("add_patient", _params, socket) do
    socket =
      socket
      |> assign(
        live_action: :new,
        modal_title: gettext("Add Patient"),
        show_modal: true,
        patient: %Patient{},
        changeset: Patients.change_patient(%Patient{}),
        filtered_cities: []
      )
      |> assign(modal_action: :new)

    {:noreply, socket}
  end

  @impl true
  def handle_event("filter_cities", %{"item" => %{"county_id" => county_id}}, socket) do
    filtered_cities =
      socket.assigns.all_cities
      |> Enum.filter(&(to_string(&1.county_id) == county_id))
      |> Enum.uniq_by(& &1.name)
      |> Enum.sort_by(& &1.name)

    {:noreply, assign(socket, :filtered_cities, filtered_cities)}
  end

  def handle_event("validate_modal", %{"item" => params}, socket) do
    filtered_cities =
      if params["county_id"] in [nil, ""] do
        []
      else
        socket.assigns.all_cities
        |> Enum.filter(&(to_string(&1.county_id) == params["county_id"]))
        |> Enum.uniq_by(& &1.name)
        |> Enum.sort_by(& &1.name)
      end

    params = Patients.enrich_patient_params_from_pid(params)

    county_input = params["county_name"] || ""

    filtered_counties =
      if county_input == "" do
        []
      else
        socket.assigns.county_list
        |> Enum.filter(fn %County{name: name} ->
          String.starts_with?(
            String.downcase(name),
            String.downcase(county_input)
          )
        end)
        |> Enum.map(& &1.name)
      end

    changeset =
      validate_patient(socket.assigns.patient, params)
      |> Map.put(:action, :validate)

    form = to_form(changeset, as: :item)

    {:noreply,
     socket
     |> assign(changeset: changeset, modal_form: form)
     |> assign(filtered_counties: filtered_counties)
     |> assign(:filtered_cities, filtered_cities)}
  end

  @impl true
  def handle_event("save_modal", %{"item" => params}, socket) do
    current_user = socket.assigns.current_user

    case socket.assigns.modal_action do
      :new ->
        url_fun = &url(~p"/auth/users/confirm/#{&1}")

        case Patients.create_user_and_patient(params, current_user, url_fun) do
          {:ok, _patient} ->
            socket =
              socket
              |> put_flash(:info, gettext("Patient created successfully."))

            {:noreply, push_patch(socket, to: socket.assigns.patch_return_to)}

          {:error, changeset} ->
            {:noreply, assign(socket, :changeset, changeset)}
        end

      :edit ->
        patient = socket.assigns.patient

        case Patients.update_patient_with_user(patient, params, current_user) do
          {:ok, _patient} ->
            socket =
              socket
              |> put_flash(:info, gettext("Patient updated successfully."))

            {:noreply, push_patch(socket, to: socket.assigns.patch_return_to)}

          {:error, failed_changeset} ->
            form_changeset =
              Ecto.Changeset.cast(
                {%{}, @form_fields_with_types},
                params,
                Map.keys(@form_fields_with_types)
              )

            final_changeset = Enum.reduce(failed_changeset.errors, form_changeset, &add_error/2)

            {:noreply, assign(socket, :changeset, final_changeset)}
        end
    end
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
    {:noreply, push_patch(socket, to: ~p"/backoffice/patients")}
  end

  @impl true
  def handle_event("sort", %{"field" => field_str}, socket) do
    current_sort_by = socket.assigns.sort_by
    current_sort_dir = socket.assigns.sort_direction

    new_sort_dir =
      if Atom.to_string(current_sort_by) == field_str do
        if current_sort_dir == :asc, do: :desc, else: :asc
      else
        :asc
      end

    search_form = socket.assigns.search_form
    current_search_params = if search_form, do: search_form.params, else: %{}

    all_params =
      current_search_params
      |> Map.merge(%{
        "sort_by" => field_str,
        "sort_direction" => Atom.to_string(new_sort_dir)
      })
      |> Map.drop(["page"])

    {:noreply, push_patch(socket, to: ~p"/backoffice/patients?#{all_params}")}
  end

  @impl true
  def handle_event("delete", %{"id" => encrypted_id}, socket) do
    case decrypt_id(encrypted_id) do
      {:ok, patient_id} ->
        handle_patient_deletion(socket, patient_id)

      {:error, :invalid} ->
        {:noreply, put_flash(socket, :error, gettext("Something went wrong. Please try again."))}
    end
  end

  @impl true
  def handle_info({ModalFormComponent, {:saved, _item}}, socket) do
    socket =
      socket
      |> put_flash(:info, gettext("Patient saved successfully."))

    {:noreply, push_patch(socket, to: socket.assigns.patch_return_to)}
  end

  # --- Helper Functions ---

  defp set_modal_state_from_params(socket, %{"action" => "edit", "id" => encrypted_id}) do
    case decrypt_id(encrypted_id) do
      {:ok, id} -> handle_edit_patient(socket, id)
      {:error, :invalid} -> handle_invalid_patient_id(socket)
    end
  end

  defp set_modal_state_from_params(socket, %{"action" => "new"}) do
    socket
    |> assign(
      live_action: :new,
      modal_title: gettext("Add Patient"),
      show_modal: true,
      patient: %Patient{},
      changeset: Patients.change_patient(%Patient{}),
      filtered_cities: []
    )
    |> assign(modal_action: :new)
  end

  defp set_modal_state_from_params(socket, _params) do
    if socket.assigns.show_modal && socket.assigns.live_action not in [:new, :edit] do
      hide_and_reset_modal(socket)
    else
      socket
    end
  end

  defp hide_and_reset_modal(socket) do
    assign(socket,
      show_modal: false,
      live_action: :index,
      patient: nil,
      changeset: nil,
      modal_title: nil,
      filtered_cities: []
    )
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

    {:noreply, push_patch(socket, to: ~p"/backoffice/patients?#{all_params}")}
  end

  defp assign_columns_and_actions(socket) do
    return_path = socket.assigns.patch_return_to

    columns = [
      %{
        header: gettext("First Name"),
        component: &name_cell/1,
        key: :first_name,
        field: "first_name"
      },
      %{
        header: gettext("Last Name"),
        component: &name_cell/1,
        key: :last_name,
        field: "last_name"
      },
      %{header: gettext("PID"), component: &text_cell/1, key: :pid, field: "pid"},
      %{
        header: gettext("Birth Date"),
        component: &date_cell/1,
        key: :birth_date,
        field: "birth_date"
      },
      %{header: gettext("Gender"), component: &text_cell/1, key: :gender, field: "gender"},
      %{
        header: gettext("CI Series"),
        component: &text_cell/1,
        key: :ci_series,
        field: "ci_series"
      },
      %{
        header: gettext("CI Number"),
        component: &text_cell/1,
        key: :ci_number,
        field: "ci_number"
      },
      %{
        header: gettext("Insurance House"),
        component: &insurance_house_cell/1,
        field: "insurance_house"
      },
      %{header: gettext("City"), component: &related_name_cell/1, relation: :city, field: "city"},
      %{
        header: gettext("County"),
        component: &related_name_cell/1,
        relation: :county,
        field: "county"
      },
      %{header: gettext("Address"), component: &text_cell/1, key: :address, field: "address"},
      %{header: gettext("Phone"), component: &text_cell/1, key: :phone, field: "phone"}
    ]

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
      },
      %{
        component: fn assigns ->
          encrypted_id = encrypt_id(assigns.row.id)

          assigns = assign(assigns, :encrypted_id, encrypted_id)

          ~H"""
          <button
            phx-click="delete"
            phx-value-id={@encrypted_id}
            data-confirm={gettext("Are you sure you want to delete this patient?")}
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
        label: gettext("First Name"),
        field: :search_first_name,
        placeholder: gettext("First Name...")
      },
      %{
        label: gettext("Last Name"),
        field: :search_last_name,
        placeholder: gettext("Last Name...")
      },
      %{label: gettext("PID"), field: :search_pid, placeholder: gettext("PID...")}
    ]

    dropdowns = [
      %{
        label: gettext("Insurance House"),
        field: :search_insurance_house_id,
        options: [{gettext("All"), ""} | socket.assigns.insurance_houses]
      }
    ]

    assign(socket,
      columns: columns,
      actions: actions,
      filters: filters,
      dropdowns: dropdowns,
      show_dropdown: true
    )
  end

  defp assign_patients(socket, search_params, page) do
    opts = [
      page: page,
      page_size: @default_page_size,
      sort_by: socket.assigns.sort_by,
      sort_direction: socket.assigns.sort_direction
    ]

    paginated_result = Patients.list_patients(search_params, opts)

    assign(socket, patients: paginated_result.entries, page: paginated_result)
  end

  defp get_sort_params(params) do
    sort_by_str = params["sort_by"] || "last_name"
    sort_direction_str = params["sort_direction"] || "asc"
    sort_direction = if sort_direction_str == "desc", do: :desc, else: :asc
    {String.to_atom(sort_by_str), sort_direction}
  end

  defp get_page_param(params) do
    case Integer.parse(params["page"] || "1") do
      {page, ""} when page > 0 -> page
      _ -> 1
    end
  end

  defp assign_search_form(socket, params) do
    fields_with_types = %{
      search_first_name: :string,
      search_last_name: :string,
      search_pid: :string,
      search_insurance_house_id: :string
    }

    atom_keyed_params =
      params
      |> Enum.map(fn {k, v} -> {String.to_atom(k), v} end)
      |> Enum.into(%{})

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
    page_param =
      if socket.assigns.page && socket.assigns.page.page_number > 1,
        do: %{"page" => socket.assigns.page.page_number},
        else: %{}

    clean_query_params = Map.drop(all_url_params, ["action", "id"])
    all_params = Map.merge(clean_query_params, page_param)

    all_params =
      if Map.get(all_params, "page") == 1, do: Map.drop(all_params, ["page"]), else: all_params

    patch_return_to = ~p"/backoffice/patients?#{all_params}"
    assign(socket, :patch_return_to, patch_return_to)
  end

  defp assign_page_title(socket) do
    page_title =
      case socket.assigns.live_action do
        :new -> gettext("Add New Patient")
        :edit -> gettext("Edit Patient")
        _ -> gettext("Patients")
      end

    assign(socket, :page_title, page_title)
  end

  def validate_patient(item, params) do
    params =
      params
      |> Map.put(
        "gender",
        UserUtils.extract_gender_from_pid(params["pid"] || "")
      )
      |> case do
        p when is_map(p) ->
          case UserUtils.extract_birth_date_from_pid(p["pid"] || "") do
            {:ok, date} -> Map.put(p, "birth_date", Date.to_iso8601(date))
            :error -> p
          end
      end

    Patient.changeset(item, params)
  end

  def text_cell(assigns) do
    assigns = Map.put(assigns, :text_value, Map.get(assigns.row, assigns.key))

    ~H"""
    <span>{@text_value}</span>
    """
  end

  def name_cell(assigns) do
    user = assigns.row.user
    text_value = if user, do: Map.get(user, assigns.key), else: ""
    assigns = Map.put(assigns, :text_value, text_value)

    ~H"""
    <span>{@text_value}</span>
    """
  end

  def date_cell(assigns) do
    formatted_date =
      case Map.get(assigns.row, assigns.key) do
        nil -> "-"
        date -> Calendar.strftime(date, "%d-%m-%Y")
      end

    assigns = Map.put(assigns, :formatted_date, formatted_date)

    ~H"""
    <span>{@formatted_date}</span>
    """
  end

  def related_name_cell(assigns) do
    relation = Map.get(assigns.row, assigns.relation)
    text_value = if relation, do: relation.name, else: "–"
    assigns = Map.put(assigns, :text_value, text_value)

    ~H"""
    <span>{@text_value}</span>
    """
  end

  def insurance_house_cell(assigns) do
    house = assigns.row.insurance_house
    text_value = if house, do: house.name, else: "–"
    assigns = Map.put(assigns, :text_value, text_value)

    ~H"""
    <span class="whitespace-nowrap overflow-hidden text-ellipsis">{@text_value}</span>
    """
  end

  defp handle_patient_deletion(socket, patient_id) do
    case Patients.get_patient_with_user(patient_id) do
      nil ->
        {:noreply, put_flash(socket, :error, gettext("Patient not found."))}

      %Patient{user: user} = _patient ->
        case Accounts.mark_user_deleted(user) do
          {:ok, _} ->
            {:noreply,
             socket
             |> put_flash(:info, gettext("Patient deleted successfully."))
             |> push_patch(to: socket.assigns.patch_return_to)}

          {:error, _} ->
            {:noreply, put_flash(socket, :error, gettext("Error deleting patient."))}
        end
    end
  end

  defp handle_edit_patient(socket, id) do
    case Patients.get_patient_with_user(id) do
      nil ->
        socket
        |> put_flash(:error, gettext("Patient not found."))
        |> hide_and_reset_modal()

      patient ->
        build_edit_patient_form(socket, patient)
    end
  end

  defp build_edit_patient_form(socket, patient) do
    form_data =
      %{
        email: patient.user.email,
        first_name: patient.user.first_name,
        last_name: patient.user.last_name
      }
      |> Map.merge(Map.from_struct(patient))
      |> Enum.into(%{}, fn {k, v} -> {k, v} end)

    changeset =
      Ecto.Changeset.cast(
        {%{}, @form_fields_with_types},
        form_data,
        Map.keys(@form_fields_with_types)
      )

    filtered_cities =
      socket.assigns.all_cities
      |> Enum.filter(&(to_string(&1.county_id) == to_string(patient.county_id)))

    socket
    |> assign(
      live_action: :edit,
      modal_title: gettext("Edit Patient"),
      show_modal: true,
      patient: patient,
      filtered_cities: filtered_cities
    )
    |> assign(modal_action: :edit)
    |> assign(changeset: changeset)
  end

  defp handle_invalid_patient_id(socket) do
    socket
    |> put_flash(:error, gettext("Something went wrong. Please try again."))
    |> hide_and_reset_modal()
  end
end
