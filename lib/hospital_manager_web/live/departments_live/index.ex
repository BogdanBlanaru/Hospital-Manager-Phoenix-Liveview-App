defmodule HospitalManagerWeb.DepartmentsLive.Index do
  use HospitalManagerWeb, :live_view

  alias HospitalManager.Departments
  alias HospitalManager.Departments.Department
  alias HospitalManager.Utils.BreadcrumbHelper
  alias HospitalManager.Utils.LiveViewHelpers

  @impl true
  def mount(params, session, socket) do
    filters = %{
      "search_name" => "",
      "search_inserted_by" => "",
      "search_updated_by" => ""
    }

    search_form = to_form(filters, as: :filters)

    page =
      Departments.list_departments_paginated(%{
        "page" => 1,
        "sort_by" => "name",
        "sort_direction" => "asc",
        "search_name" => "",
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
      |> assign(:sort_by, :name)
      |> assign(:sort_direction, :asc)
      |> assign(:query_params, %{})
      |> assign(:page_title, gettext("Departments"))
      |> assign(:current_path, ~p"/backoffice/departments")
      |> assign(:page, page)
      |> assign(:actions, actions())

    {:ok, socket}
  end

  def handle_event("search", %{"filters" => filters}, socket),
    do: handle_event("search", filters, socket)

  def handle_event("search", filters, socket) do
    search_name = Map.get(filters, "search_name", "")
    search_inserted_by = Map.get(filters, "search_inserted_by", "")
    search_updated_by = Map.get(filters, "search_updated_by", "")

    current_filters = socket.assigns.filters || %{}
    current_search = Map.get(current_filters, "search_name", "")
    current_inserted_by = Map.get(current_filters, "search_inserted_by", "")
    current_updated_by = Map.get(current_filters, "search_updated_by", "")

    if String.trim(search_name) == String.trim(current_search) and
         String.trim(search_inserted_by) == String.trim(current_inserted_by) and
         String.trim(search_updated_by) == String.trim(current_updated_by) do
      page =
        Departments.list_departments_paginated(%{
          "page" => (socket.assigns.page && socket.assigns.page.page_number) || 1,
          "sort_by" => Atom.to_string(socket.assigns.sort_by),
          "sort_direction" => Atom.to_string(socket.assigns.sort_direction),
          "search_name" => search_name,
          "search_inserted_by" => search_inserted_by,
          "search_updated_by" => search_updated_by
        })

      new_filters = %{
        "search_name" => search_name,
        "search_inserted_by" => search_inserted_by,
        "search_updated_by" => search_updated_by
      }

      search_form = to_form(new_filters, as: :filters)

      query_params = %{
        "search_name" => search_name,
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
        "search_name" => search_name,
        "search_inserted_by" => search_inserted_by,
        "search_updated_by" => search_updated_by,
        "page" => 1,
        "sort_by" => Atom.to_string(socket.assigns.sort_by),
        "sort_direction" => Atom.to_string(socket.assigns.sort_direction)
      }

      {:noreply, push_patch(socket, to: ~p"/backoffice/departments?#{query_params}")}
    end
  end

  def handle_event("clear_search", _params, socket) do
    {:noreply, push_patch(socket, to: ~p"/backoffice/departments")}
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
    search_name = Map.get(current_filters, "search_name", "")
    search_inserted_by = Map.get(current_filters, "search_inserted_by", "")
    search_updated_by = Map.get(current_filters, "search_updated_by", "")

    query_params = %{
      "search_name" => search_name,
      "search_inserted_by" => search_inserted_by,
      "search_updated_by" => search_updated_by,
      "page" => 1,
      "sort_by" => field,
      "sort_direction" => new_sort_dir
    }

    {:noreply,
     socket
     |> assign(:query_params, query_params)
     |> push_patch(to: ~p"/backoffice/departments?#{query_params}")}
  end

  @impl true
  def handle_params(%{"id" => encrypted_id}, _url, socket)
      when socket.assigns.live_action == :edit do
    case LiveViewHelpers.decrypt_id(encrypted_id) do
      {:ok, id} ->
        department = Departments.get_department!(id)
        page = (socket.assigns.page && socket.assigns.page.page_number) || 1

        {:noreply,
         socket
         |> assign(:modal_title, "Edit Department")
         |> assign(:department, department)
         |> assign(
           :changeset,
           Departments.change_department(department, %{}, socket.assigns.current_user)
         )
         |> assign(:patch_return_to, ~p"/backoffice/departments?page=#{page}")}

      {:error, :invalid} ->
        {:noreply,
         socket
         |> put_flash(:error, gettext("Something went wrong. Please try again."))
         |> push_patch(to: ~p"/backoffice/departments")}
    end
  end

  @impl true
  def handle_params(params, _url, socket) do
    live_action =
      case Map.get(params, "action") do
        "new" -> :new
        "edit" -> :edit
        _ -> :index
      end

    socket =
      socket
      |> assign(:live_action, live_action)
      |> BreadcrumbHelper.assign_breadcrumbs(__MODULE__, live_action, params)

    filters = %{
      "search_name" => Map.get(params, "search_name", ""),
      "search_inserted_by" => Map.get(params, "search_inserted_by", ""),
      "search_updated_by" => Map.get(params, "search_updated_by", "")
    }

    search_form = to_form(filters, as: :filters)
    page_number = Map.get(params, "page", "1") |> String.to_integer()
    sort_by = params |> Map.get("sort_by", "name") |> then(&safe_to_existing_atom(&1, :name))
    sort_direction = params |> Map.get("sort_direction", "asc") |> String.to_atom()

    query_params = %{
      "search_name" => filters["search_name"],
      "search_inserted_by" => filters["search_inserted_by"],
      "search_updated_by" => filters["search_updated_by"],
      "page" => page_number,
      "sort_by" => Atom.to_string(sort_by),
      "sort_direction" => Atom.to_string(sort_direction)
    }

    case live_action do
      :edit ->
        handle_edit_params(params, socket, query_params)

      :new ->
        handle_new_params(socket, query_params)

      :index ->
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
    case LiveViewHelpers.decrypt_id(params["id"]) do
      {:ok, id} ->
        department = Departments.get_department!(id)

        changeset =
          Departments.change_department(department, %{}, socket.assigns.current_user)

        current_filters = socket.assigns.filters || %{}

        return_params = %{
          "page" => to_string(query_params["page"]),
          "sort_by" => query_params["sort_by"],
          "sort_direction" => query_params["sort_direction"],
          "search_name" => Map.get(current_filters, "search_name", ""),
          "search_inserted_by" => Map.get(current_filters, "search_inserted_by", ""),
          "search_updated_by" => Map.get(current_filters, "search_updated_by", "")
        }

        {:noreply,
         socket
         |> assign(:modal_title, "Edit Department")
         |> assign(:department, department)
         |> assign(:changeset, changeset)
         |> assign(:patch_return_to, ~p"/backoffice/departments?#{return_params}")
         |> assign(:query_params, query_params)}

      {:error, :invalid} ->
        {:noreply,
         socket
         |> put_flash(:error, gettext("Something went wrong. Please try again."))
         |> push_patch(to: ~p"/backoffice/departments")}
    end
  end

  defp handle_new_params(socket, query_params) do
    changeset =
      Departments.change_department(%Department{}, %{}, socket.assigns.current_user)

    current_filters = socket.assigns.filters || %{}

    return_params = %{
      "page" => to_string(query_params["page"]),
      "sort_by" => query_params["sort_by"],
      "sort_direction" => query_params["sort_direction"],
      "search_name" => Map.get(current_filters, "search_name", ""),
      "search_inserted_by" => Map.get(current_filters, "search_inserted_by", ""),
      "search_updated_by" => Map.get(current_filters, "search_updated_by", "")
    }

    {:noreply,
     socket
     |> assign(:modal_title, "Add Department")
     |> assign(:department, %Department{})
     |> assign(:changeset, changeset)
     |> assign(:patch_return_to, ~p"/backoffice/departments?#{return_params}")
     |> assign(:query_params, query_params)}
  end

  defp handle_index_params(socket, context) do
    page = Departments.list_departments_paginated(context.query_params)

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

          encrypted_id = LiveViewHelpers.encrypt_id(assigns.row.id)

          edit_path =
            ~p"/backoffice/departments?page=#{page}&action=edit&id=#{encrypted_id}"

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
    allowed = ~w(name inserted_by updated_by)a

    if str in Enum.map(allowed, &Atom.to_string/1) do
      String.to_existing_atom(str)
    else
      fallback
    end
  end

  @impl true
  def handle_info(
        {HospitalManagerWeb.Live.Components.ModalFormComponent, {:saved, _department}},
        socket
      ) do
    socket =
      socket
      |> reload_departments_page()
      |> put_flash(:info, gettext("Department saved successfully."))
      |> push_patch(to: socket.assigns.patch_return_to)

    {:noreply, socket}
  end

  defp reload_departments_page(socket) do
    filters = socket.assigns.filters || %{}

    page =
      HospitalManager.Departments.list_departments_paginated(%{
        "page" => socket.assigns.page.page_number,
        "sort_by" => Atom.to_string(socket.assigns.sort_by),
        "sort_direction" => Atom.to_string(socket.assigns.sort_direction),
        "search_name" => Map.get(filters, "search_name", ""),
        "search_inserted_by" => Map.get(filters, "search_inserted_by", ""),
        "search_updated_by" => Map.get(filters, "search_updated_by", "")
      })

    assign(socket, :page, page)
  end

  defp columns do
    [
      %{
        header: gettext("Name"),
        field: :name,
        component: fn assigns -> ~H"{@row.name}" end
      }
    ]
  end
end
