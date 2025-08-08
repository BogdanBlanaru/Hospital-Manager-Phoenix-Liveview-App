defmodule HospitalManagerWeb.HospitalisationLive.Index do
  use HospitalManagerWeb, :live_view
  use Gettext, backend: HospitalManagerWeb.Gettext
  import Ecto.Query

  alias HospitalManager.Hospitalisations
  alias HospitalManager.Hospitalisations.Hospitalisation
  alias HospitalManager.Repo
  alias HospitalManager.Sequences.Sequence
  alias HospitalManager.Utils.BreadcrumbHelper
  require Logger

  @impl true
  def mount(params, session, socket) do
    columns = [
      %{
        header: gettext("Patient"),
        component: &patient_name_cell/1,
        key: :patient,
        field: :patient_name
      },
      %{
        header: gettext("Doctor"),
        component: &doctor_name_cell/1,
        key: :doctor,
        field: :doctor_name
      },
      %{header: gettext("Number"), component: &text_cell/1, key: :number, field: :number},
      %{header: gettext("Type"), component: &enum_cell/1, key: :type, field: :type},
      %{
        header: gettext("Admission Date"),
        component: &date_cell/1,
        key: :admission_date,
        field: :admission_date
      },
      %{
        header: gettext("Department"),
        component: &department_cell/1,
        key: :department,
        field: :department_id
      }
    ]

    filters = [
      %{
        label: gettext("Patient"),
        field: :search_patient_name,
        placeholder: gettext("Patient name...")
      },
      %{
        label: gettext("Doctor"),
        field: :search_doctor_name,
        placeholder: gettext("Doctor name...")
      },
      %{label: gettext("Number"), field: :search_number, placeholder: gettext("Number...")},
      %{
        label: gettext("Type"),
        field: :search_type,
        placeholder: gettext("Type (day/continuous)...")
      },
      %{
        label: gettext("Department"),
        field: :search_department,
        placeholder: gettext("Department...")
      }
    ]

    initial_filters = %{
      "search_patient_name" => "",
      "search_doctor_name" => "",
      "search_number" => "",
      "search_type" => "",
      "search_department" => "",
      "search_inserted_by" => "",
      "search_updated_by" => ""
    }

    search_form = to_form(initial_filters, as: :filters)

    socket =
      socket
      |> BreadcrumbHelper.assign_breadcrumbs(__MODULE__, :index, params)
      |> assign_new(:current_user, fn -> Map.get(session, "current_user") end)
      |> assign(
        page_title: gettext("Hospitalisations"),
        show_modal: false,
        modal_title: gettext("Add Hospitalisation"),
        columns: columns,
        actions: [],
        filters_config: filters,
        show_row_number: true,
        type_options: Hospitalisations.list_types_for_select(),
        department_options: Hospitalisations.list_departments_for_select(),
        current_path: ~p"/backoffice/hospitalisations",
        selected_patient_name: nil,
        selected_patient_id: nil,
        selected_doctor_name: nil,
        selected_doctor_id: nil,
        selected_department_name: nil,
        department_search_results: [],
        show_patient_pop_up: false,
        show_doctor_pop_up: false,
        last_form_params: %{},
        live_action: :index,
        search_form: search_form,
        filters: initial_filters,
        sort_by: :admission_date,
        sort_direction: :desc,
        query_params: %{},
        on_clear_path: ~p"/backoffice/hospitalisations",
        on_clear_event: "clear_search",
        submitted?: false
      )

    {:ok, load_hospitalisations(socket, params)}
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

    socket = load_hospitalisations(socket, params)

    {:noreply, socket}
  end

  @impl true
  def handle_event("new", _params, socket) do
    # Preview the next number without incrementing the sequence
    preview_number = peek_next_number()
    changeset = Ecto.Changeset.cast(%Hospitalisation{}, %{number: preview_number}, [:number])

    socket =
      assign(socket,
        show_modal: true,
        changeset: changeset,
        selected_patient_name: nil,
        selected_patient_id: nil,
        selected_doctor_name: nil,
        selected_doctor_id: nil,
        selected_department_name: nil,
        show_patient_pop_up: false,
        show_doctor_pop_up: false,
        live_action: :new
      )

    {:noreply, socket}
  end

  @impl true
  def handle_event("close_modal", _, socket) do
    {:noreply, assign(socket, :show_modal, false)}
  end

  @impl true
  def handle_event("open_patient_pop_up", _, socket) do
    {:noreply, assign(socket, show_patient_pop_up: true, show_doctor_pop_up: false)}
  end

  @impl true
  def handle_event("open_doctor_pop_up", _, socket) do
    {:noreply, assign(socket, show_doctor_pop_up: true, show_patient_pop_up: false)}
  end

  @impl true
  def handle_event("close_popup", _params, socket) do
    {:noreply, assign(socket, show_patient_pop_up: false, show_doctor_pop_up: false)}
  end

  @impl true
  def handle_event("search-departments", %{"query" => query}, socket) do
    results = HospitalManager.Departments.search_departments_for_selection(query)
    {:noreply, assign(socket, department_search_results: results)}
  end

  @impl true
  def handle_event("validate_modal", %{"item" => item_params}, socket) do
    enhanced_params =
      item_params
      |> maybe_add_patient_id(socket.assigns.selected_patient_id)
      |> maybe_add_doctor_id(socket.assigns.selected_doctor_id)
      |> maybe_add_department(socket.assigns.selected_department_name)

    current_data = socket.assigns.changeset.data

    changeset =
      HospitalManager.Hospitalisations.change_hospitalisation(
        current_data,
        enhanced_params,
        socket.assigns.current_user
      )
      |> maybe_set_validate_action(socket.assigns.submitted?)

    {:noreply, assign(socket, changeset: changeset)}
  end

  @impl true
  def handle_event("save_modal", %{"item" => item_params}, socket) do
    enhanced_params =
      item_params
      |> maybe_add_patient_id(socket.assigns.selected_patient_id)
      |> maybe_add_doctor_id(socket.assigns.selected_doctor_id)
      |> maybe_add_department(socket.assigns.selected_department_name)

    socket = assign(socket, submitted?: true)

    if Map.get(enhanced_params, "department_id") in [nil, ""] do
      changeset =
        HospitalManager.Hospitalisations.change_hospitalisation(
          %Hospitalisation{},
          enhanced_params,
          socket.assigns.current_user
        )
        |> Ecto.Changeset.add_error(:department_id, gettext("Department can't be blank"))
        |> Map.put(:action, :insert)

      {:noreply, assign(socket, changeset: changeset, submitted?: true)}
    else
      case HospitalManager.Sequences.get_next_number("hospitalisation") do
        {:ok, number} ->
          enhanced_params = Map.put(enhanced_params, "number", number)
          handle_create_hospitalisation(enhanced_params, socket)

        {:error, _reason} ->
          socket =
            put_flash(socket, :error, gettext("Could not generate hospitalisation number."))

          {:noreply, socket}
      end
    end
  end

  @impl true
  def handle_event("select-department", %{"name" => department_name}, socket) do
    socket =
      assign(socket,
        selected_department_name: department_name,
        department_search_results: []
      )

    {:noreply, socket}
  end

  @impl true
  def handle_event("search", %{"filters" => filters}, socket) do
    search_params = %{
      "page" => "1",
      "search_patient_name" => Map.get(filters, "search_patient_name", ""),
      "search_doctor_name" => Map.get(filters, "search_doctor_name", ""),
      "search_number" => Map.get(filters, "search_number", ""),
      "search_type" => Map.get(filters, "search_type", ""),
      "search_department" => Map.get(filters, "search_department", ""),
      "search_inserted_by" => Map.get(filters, "search_inserted_by", ""),
      "search_updated_by" => Map.get(filters, "search_updated_by", "")
    }

    search_params =
      Map.merge(search_params, %{
        "sort_by" => Atom.to_string(socket.assigns.sort_by),
        "sort_direction" => if(socket.assigns.sort_direction == :asc, do: "asc", else: "desc")
      })

    path = ~p"/backoffice/hospitalisations?#{search_params}"

    {:noreply, push_patch(socket, to: path)}
  end

  @impl true
  def handle_event("clear_search", _value, socket) do
    {:noreply, push_patch(socket, to: ~p"/backoffice/hospitalisations")}
  end

  @impl true
  def handle_event("sort", %{"field" => field}, socket) do
    field_atom = String.to_existing_atom(field)

    sort_direction =
      determine_sort_direction(socket.assigns.sort_by, socket.assigns.sort_direction, field_atom)

    sort_params = build_sort_params(field_atom, sort_direction, socket.assigns.filters)
    path = ~p"/backoffice/hospitalisations?#{sort_params}"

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
        "search_patient_name" => filters["search_patient_name"] || "",
        "search_doctor_name" => filters["search_doctor_name"] || "",
        "search_number" => filters["search_number"] || "",
        "search_type" => filters["search_type"] || "",
        "search_department" => filters["search_department"] || "",
        "search_inserted_by" => filters["search_inserted_by"] || "",
        "search_updated_by" => filters["search_updated_by"] || ""
      })

    path = ~p"/backoffice/hospitalisations?#{page_params}"

    {:noreply, push_patch(socket, to: path)}
  end

  defp maybe_set_validate_action(changeset, true), do: Map.put(changeset, :action, :validate)
  defp maybe_set_validate_action(changeset, _), do: changeset

  defp maybe_add_patient_id(params, nil), do: params

  defp maybe_add_patient_id(params, patient_id) do
    if Map.get(params, "patient_id") in [nil, ""],
      do: Map.put(params, "patient_id", to_string(patient_id)),
      else: params
  end

  defp maybe_add_doctor_id(params, nil), do: params

  defp maybe_add_doctor_id(params, doctor_id) do
    if Map.get(params, "doctor_id") in [nil, ""],
      do: Map.put(params, "doctor_id", to_string(doctor_id)),
      else: params
  end

  defp maybe_add_department(params, nil), do: params

  defp maybe_add_department(params, department_name) do
    # department_name is the selected department's name, need to find its id
    if Map.get(params, "department_id") in [nil, ""] and not is_nil(department_name) and
         department_name != "" do
      department =
        HospitalManager.Departments.list_departments_paginated(%{
          "search_name" => department_name,
          "page_size" => 1
        })
        |> Map.get(:entries, [])
        |> Enum.find(fn d -> d.name == department_name end)

      if department do
        Map.put(params, "department_id", department.id)
      else
        params
      end
    else
      params
    end
  end

  @impl true
  def handle_info(
        {HospitalManagerWeb.Live.Components.SelectionPopUp, :close_popup},
        socket
      ) do
    socket =
      socket
      |> assign(:show_patient_pop_up, false)
      |> assign(:show_doctor_pop_up, false)

    {:noreply, socket}
  end

  @impl true
  def handle_info(
        {HospitalManagerWeb.Live.Components.SelectionPopUp,
         {:item_selected, %{id: id, name: name}}},
        socket
      ) do
    if socket.assigns.show_patient_pop_up do
      socket =
        assign(socket,
          selected_patient_name: name,
          selected_patient_id: id,
          show_patient_pop_up: false
        )

      {:noreply, socket}
    else
      if socket.assigns.show_doctor_pop_up do
        socket =
          assign(socket,
            selected_doctor_name: name,
            selected_doctor_id: id,
            show_doctor_pop_up: false
          )

        {:noreply, socket}
      else
        Logger.warning(
          "Received item_selected from SelectionPopUp but neither patient nor doctor pop-up was active."
        )

        {:noreply, socket}
      end
    end
  end

  defp peek_next_number do
    seq =
      Repo.one(
        from s in Sequence, where: s.doc_type == "hospitalisation" and is_nil(s.deleted_at)
      )

    if seq do
      next_value = (seq.current_value || seq.initial_value) + seq.increment
      HospitalManager.Sequences.format_sequence_number(seq, next_value)
    else
      ""
    end
  end

  defp load_hospitalisations(socket, params) do
    page_number = Map.get(params, "page", "1") |> to_string() |> String.to_integer()
    sort_by = Map.get(params, "sort_by", "admission_date") |> String.to_atom()
    sort_direction = if Map.get(params, "sort_direction") == "desc", do: :desc, else: :asc

    filters = extract_filters(params)
    search_form = to_form(filters, as: :filters)
    query_params = build_query_params(filters, sort_by, sort_direction, page_number)

    page = Hospitalisations.list_hospitalisations_paginated(query_params)

    socket
    |> assign(
      page: page,
      hospitalisations: page.entries,
      filters: filters,
      search_form: search_form,
      query_params: query_params,
      sort_by: sort_by,
      sort_direction: sort_direction
    )
  end

  defp handle_create_hospitalisation(enhanced_params, socket) do
    case HospitalManager.Hospitalisations.create_hospitalisation(
           enhanced_params,
           socket.assigns.current_user
         ) do
      {:ok, _hospitalisation} ->
        socket =
          socket
          |> put_flash(:info, gettext("Hospitalisation added successfully."))
          |> assign(show_modal: false)
          |> load_hospitalisations(socket.assigns.query_params)

        {:noreply, socket}

      {:error, %Ecto.Changeset{} = changeset} ->
        changeset = Map.put(changeset, :action, :insert)
        {:noreply, assign(socket, changeset: changeset)}
    end
  end

  defp extract_filters(params) do
    %{
      "search_patient_name" => Map.get(params, "search_patient_name", ""),
      "search_doctor_name" => Map.get(params, "search_doctor_name", ""),
      "search_number" => Map.get(params, "search_number", ""),
      "search_type" => Map.get(params, "search_type", ""),
      "search_department" => Map.get(params, "search_department", ""),
      "search_inserted_by" => Map.get(params, "search_inserted_by", ""),
      "search_updated_by" => Map.get(params, "search_updated_by", "")
    }
  end

  defp determine_sort_direction(current_sort_by, current_sort_direction, new_field) do
    if current_sort_by == new_field do
      if current_sort_direction == :asc, do: :desc, else: :asc
    else
      :asc
    end
  end

  defp build_sort_params(field_atom, sort_direction, filters) do
    base_params = %{
      "page" => "1",
      "sort_by" => Atom.to_string(field_atom),
      "sort_direction" => if(sort_direction == :asc, do: "asc", else: "desc")
    }

    Map.merge(base_params, filters)
  end

  defp build_query_params(filters, sort_by, sort_direction, page_number) do
    Map.merge(filters, %{
      "sort_by" => Atom.to_string(sort_by),
      "sort_direction" => Atom.to_string(sort_direction),
      "page" => page_number
    })
  end

  defp error_for_field(changeset, field) do
    case Keyword.get(changeset.errors, field) do
      nil -> nil
      {message, _opts} -> message
    end
  end

  # --- Cell Components ---
  defp patient_name_cell(assigns) do
    ~H"""
    <.link
      :if={patient = Map.get(@row, :patient)}
      navigate={~p"/backoffice/hospitalisations/#{Map.get(@row, :id)}"}
      class="font-semibold text-blue-600 hover:text-blue-800 hover:underline transition-colors duration-200"
    >
      {if user = patient.user, do: "#{user.first_name} #{user.last_name}", else: gettext("N/A")}
    </.link>
    """
  end

  defp doctor_name_cell(assigns) do
    ~H"""
    <span>
      <%= if doctor = Map.get(@row, :doctor) do %>
        {if md = doctor.medical_doctor, do: md.full_name, else: gettext("N/A")}
      <% else %>
        {gettext("N/A")}
      <% end %>
    </span>
    """
  end

  defp department_cell(assigns) do
    ~H"""
    <span>
      <%= if department = Map.get(@row, :department) do %>
        {department.name}
      <% else %>
        {gettext("N/A")}
      <% end %>
    </span>
    """
  end

  defp text_cell(assigns), do: ~H"<span>{Map.get(@row, @key)}</span>"

  defp date_cell(assigns) do
    ~H"""
    <span>{if date = Map.get(@row, @key), do: Calendar.strftime(date, "%d-%m-%Y"), else: "-"}</span>
    """
  end

  defp enum_cell(assigns) do
    ~H"""
    <span>
      {case Map.get(@row, @key) do
        nil -> ""
        :day -> gettext("Day")
        :continuous -> gettext("Continuous")
        value -> to_string(value)
      end}
    </span>
    """
  end
end
