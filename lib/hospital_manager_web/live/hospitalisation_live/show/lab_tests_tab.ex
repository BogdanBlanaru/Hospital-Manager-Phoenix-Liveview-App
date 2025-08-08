defmodule HospitalManagerWeb.HospitalisationLive.Show.LabTestsTab do
  @moduledoc """
  A LiveComponent that renders the lab tests for a specific hospitalisation.
  It handles listing tests, viewing the details of a single test (including its items),
  and provides the user actions to create new tests or add procedures to an existing test.
  """
  use HospitalManagerWeb, :live_component
  use Gettext, backend: HospitalManagerWeb.Gettext

  alias HospitalManager.LaboratoryServicesNomenclature
  alias HospitalManager.LabTests
  alias HospitalManager.Utils.LiveViewHelpers
  alias HospitalManager.Utils.SelectOptions

  @impl true
  def mount(socket) do
    {:ok,
     socket
     |> assign(
       page: nil,
       view_mode: :list,
       selected_test: nil,
       sort_by: :inserted_at,
       sort_direction: :desc,
       query_params: %{},
       search_form: to_form(%{}, as: "search"),
       filters: text_filters(),
       dropdowns: dropdown_filters(),
       items_page: nil,
       items_query_params: %{},
       items_sort_by: :code,
       items_sort_direction: :asc,
       items_search_form: to_form(%{}, as: "items_search"),
       items_filters: items_text_filters(),
       patch_return_to: "#",
       # For adding services
       services_search_query: "",
       laboratory_services: [],
       selected_services: []
     )}
  end

  @impl true
  def update(assigns, socket) do
    socket = assign(socket, assigns)

    should_refresh =
      is_nil(socket.assigns.page) or Map.get(assigns, :command) == :refresh

    socket =
      if should_refresh do
        if restore_state = Map.get(assigns, :restore_state) do
          socket
          |> assign(
            query_params: Map.get(restore_state, :query_params, %{}),
            view_mode: Map.get(restore_state, :view_mode, :list)
          )
          |> refetch_data()
        else
          refetch_data(socket)
        end
      else
        socket
      end

    {:ok, socket}
  end

  defp refetch_data(socket) do
    case socket.assigns.view_mode do
      :list ->
        page =
          LabTests.list_lab_tests(
            socket.assigns.hospitalisation.id,
            socket.assigns.query_params
          )

        assign(socket, page: page)

      :details ->
        test = LabTests.get_lab_test!(socket.assigns.selected_test.id)

        items_page =
          LabTests.list_test_items(
            test.id,
            socket.assigns.items_query_params
          )

        assign(socket, selected_test: test, items_page: items_page)
    end
  end

  # --- Event Handling ---
  @impl true
  def handle_event("show_details", %{"test_id" => encrypted_test_id}, socket) do
    test_id = LiveViewHelpers.decrypt_id!(encrypted_test_id)
    test = LabTests.get_lab_test!(test_id)
    items_page = LabTests.list_test_items(test.id, socket.assigns.items_query_params)

    {:noreply, assign(socket, view_mode: :details, selected_test: test, items_page: items_page)}
  end

  @impl true
  def handle_event("show_list", _, socket) do
    page =
      LabTests.list_lab_tests(
        socket.assigns.hospitalisation.id,
        socket.assigns.query_params
      )

    {:noreply, assign(socket, view_mode: :list, selected_test: nil, page: page)}
  end

  @impl true
  def handle_event("delete", %{"id" => encrypted_item_id}, socket) do
    item_id = LiveViewHelpers.decrypt_id!(encrypted_item_id)
    item_to_delete = LabTests.get_lab_test_item!(item_id)

    case LabTests.delete_lab_test_item(item_to_delete) do
      {:ok, _} ->
        socket
        |> put_flash(:info, gettext("Item removed from test."))
        |> refetch_data()
        |> then(&{:noreply, &1})

      {:error, _} ->
        {:noreply, put_flash(socket, :error, gettext("Failed to remove item."))}
    end
  end

  @impl true
  def handle_event("sort", %{"field" => field_str}, socket) do
    case socket.assigns.view_mode do
      :list ->
        handle_sort_tests(socket, field_str)

      :details ->
        handle_sort_items(socket, field_str)
    end
  end

  @impl true
  def handle_event("search", search_params, socket) when is_map(search_params) do
    params = Map.drop(search_params, ["_target"])

    sort_opts = Map.take(socket.assigns.query_params, ["sort_by", "sort_direction"])
    search_opts = Enum.reject(params, fn {_, v} -> v == "" end) |> Map.new()
    new_query_params = Map.merge(sort_opts, search_opts)

    page =
      LabTests.list_lab_tests(socket.assigns.hospitalisation.id, new_query_params)

    search_form = to_form(params, as: "search")

    {:noreply,
     assign(socket,
       page: page,
       query_params: new_query_params,
       search_form: search_form
     )}
  end

  @impl true
  def handle_event("search_items", search_params, socket) when is_map(search_params) do
    params = Map.drop(search_params, ["_target"])

    sort_opts = Map.take(socket.assigns.items_query_params, ["sort_by", "sort_direction"])
    search_opts = Enum.reject(params, fn {_, v} -> v == "" end) |> Map.new()
    new_query_params = Map.merge(sort_opts, search_opts)

    page = LabTests.list_test_items(socket.assigns.selected_test.id, new_query_params)
    search_form = to_form(params, as: "items_search")

    {:noreply,
     assign(socket,
       items_page: page,
       items_query_params: new_query_params,
       items_search_form: search_form
     )}
  end

  @impl true
  def handle_event("clear_search", _, socket) do
    query_params = %{}

    page =
      LabTests.list_lab_tests(socket.assigns.hospitalisation.id, query_params)

    {:noreply,
     socket
     |> assign(
       page: page,
       query_params: query_params,
       search_form: to_form(%{}, as: "search"),
       sort_by: :inserted_at,
       sort_direction: :desc
     )}
  end

  @impl true
  def handle_event("clear_items_search", _, socket) do
    query_params = %{}
    page = LabTests.list_test_items(socket.assigns.selected_test.id, query_params)

    {:noreply,
     socket
     |> assign(
       items_page: page,
       items_query_params: query_params,
       items_search_form: to_form(%{}, as: "items_search"),
       items_sort_by: :code,
       items_sort_direction: :asc
     )}
  end

  @impl true
  def handle_event("paginate", %{"page" => page_str}, socket) do
    page = String.to_integer(page_str)

    case socket.assigns.view_mode do
      :list ->
        new_query_params = Map.put(socket.assigns.query_params, "page", page)

        new_page =
          LabTests.list_lab_tests(
            socket.assigns.hospitalisation.id,
            new_query_params
          )

        {:noreply, assign(socket, page: new_page, query_params: new_query_params)}

      :details ->
        new_items_query_params = Map.put(socket.assigns.items_query_params, "page", page)

        new_items_page =
          LabTests.list_test_items(socket.assigns.selected_test.id, new_items_query_params)

        {:noreply,
         assign(socket,
           items_page: new_items_page,
           items_query_params: new_items_query_params
         )}
    end
  end

  # Search services for modal
  @impl true
  def handle_event("search_services", %{"search" => %{"query" => query}}, socket) do
    services =
      if String.trim(query) == "" do
        []
      else
        LaboratoryServicesNomenclature.list_laboratory_services(%{
          "name" => query,
          "page_size" => 100
        }).entries
      end

    {:noreply, assign(socket, laboratory_services: services, services_search_query: query)}
  end

  # Toggle service selection
  @impl true
  def handle_event("toggle_service", %{"id" => id_str}, socket) do
    service_id = String.to_integer(id_str)
    selected = socket.assigns.selected_services

    new_selected =
      if service_id in selected do
        Enum.reject(selected, &(&1 == service_id))
      else
        [service_id | selected]
      end

    {:noreply, assign(socket, selected_services: new_selected)}
  end

  @impl true
  def handle_event("edit_test", %{"id" => encrypted_test_id}, socket) do
    test_id = LiveViewHelpers.decrypt_id!(encrypted_test_id)

    # Send the edit event to the parent (show.ex) with current state preserved
    send(self(), {:lab_test_edit, test_id, socket.assigns.query_params, socket.assigns.view_mode})

    {:noreply, socket}
  end

  @impl true
  def handle_event("cancel_test", %{"id" => encrypted_test_id}, socket) do
    test_id = LiveViewHelpers.decrypt_id!(encrypted_test_id)
    test = LabTests.get_lab_test!(test_id)

    case LabTests.update_lab_test(test, %{"status" => "Anulata"}, socket.assigns.current_user) do
      {:ok, _} ->
        socket
        |> put_flash(:info, gettext("Lab test cancelled successfully."))
        |> refetch_data()
        |> then(&{:noreply, &1})

      {:error, _} ->
        {:noreply, put_flash(socket, :error, gettext("Failed to cancel lab test."))}
    end
  end

  @impl true
  def handle_event("reactivate_test", %{"id" => encrypted_test_id}, socket) do
    test_id = LiveViewHelpers.decrypt_id!(encrypted_test_id)
    test = LabTests.get_lab_test!(test_id)

    case LabTests.update_lab_test(test, %{"status" => "Creata"}, socket.assigns.current_user) do
      {:ok, _} ->
        socket
        |> put_flash(:info, gettext("Lab test reactivated successfully."))
        |> refetch_data()
        |> then(&{:noreply, &1})

      {:error, _} ->
        {:noreply, put_flash(socket, :error, gettext("Failed to reactivate lab test."))}
    end
  end

  # --- Private Helpers ---
  defp handle_sort_tests(socket, field_str) do
    new_sort_dir =
      if field_str == to_string(socket.assigns.sort_by) do
        if socket.assigns.sort_direction == :asc, do: :desc, else: :asc
      else
        :asc
      end

    new_query_params =
      Map.merge(socket.assigns.query_params, %{
        "sort_by" => field_str,
        "sort_direction" => to_string(new_sort_dir)
      })

    page =
      LabTests.list_lab_tests(socket.assigns.hospitalisation.id, new_query_params)

    {:noreply,
     assign(socket,
       page: page,
       sort_by: String.to_atom(field_str),
       sort_direction: new_sort_dir,
       query_params: new_query_params
     )}
  end

  defp handle_sort_items(socket, field_str) do
    new_sort_dir =
      if field_str == to_string(socket.assigns.items_sort_by) do
        if socket.assigns.items_sort_direction == :asc, do: :desc, else: :asc
      else
        :asc
      end

    new_query_params =
      Map.merge(socket.assigns.items_query_params, %{
        "sort_by" => field_str,
        "sort_direction" => to_string(new_sort_dir)
      })

    items_page =
      LabTests.list_test_items(socket.assigns.selected_test.id, new_query_params)

    {:noreply,
     assign(socket,
       items_page: items_page,
       items_sort_by: String.to_atom(field_str),
       items_sort_direction: new_sort_dir,
       items_query_params: new_query_params
     )}
  end

  defp text_filters do
    [
      %{
        label: gettext("ID"),
        field: :search_number,
        placeholder: gettext("ID..."),
        type: "text"
      }
    ]
  end

  defp dropdown_filters do
    [
      %{
        label: gettext("Status"),
        field: :search_status,
        options: [
          {gettext("All Statuses"), ""} | SelectOptions.translated_lab_test_status_options()
        ]
      },
      %{
        label: gettext("Contract"),
        field: :search_contract,
        options: [
          {gettext("All Contracts"), ""} | SelectOptions.translated_lab_test_contract_options()
        ]
      }
    ]
  end

  defp items_text_filters do
    [
      %{
        label: gettext("Code"),
        field: :search_code,
        placeholder: gettext("Code..."),
        type: "text"
      },
      %{
        label: gettext("Procedure"),
        field: :search_name,
        placeholder: gettext("Name..."),
        type: "text"
      }
    ]
  end

  defp test_list_columns(target_pid) do
    [
      %{
        header: gettext("ID"),
        component: &link_cell/1,
        key: :number,
        field: :number,
        target: target_pid
      },
      %{
        header: gettext("Date"),
        component: &datetime_cell/1,
        key: :inserted_at,
        field: :inserted_at
      },
      %{
        header: gettext("Package"),
        component: &text_cell/1,
        key: :packet_name,
        field: :packet_name
      },
      %{header: gettext("Contract"), component: &text_cell/1, key: :contract, field: :contract},
      %{header: gettext("Status"), component: &status_cell/1, key: :status, field: :status}
    ]
  end

  defp test_items_columns do
    [
      %{
        header: gettext("Code"),
        component: &item_text_cell/1,
        key: :code,
        from: :laboratory_service,
        field: :code
      },
      %{
        header: gettext("Procedure"),
        component: &item_text_cell/1,
        key: :name,
        from: :laboratory_service,
        td_class: "px-2 py-1.5 font-medium text-gray-800",
        field: :name
      },
      %{
        header: gettext("Price"),
        component: &price_cell/1,
        key: :price,
        td_class: "px-2 py-1.5 font-semibold text-right",
        field: :price
      }
    ]
  end

  defp test_list_actions do
    [
      %{
        component: &edit_action_component/1,
        event: "edit_test",
        value_key: :id,
        title: gettext("Edit")
      },
      %{
        component: &toggle_status_action_component/1
      }
    ]
  end

  defp test_items_actions do
    [
      %{
        component: &delete_action_component/1
      }
    ]
  end

  defp link_cell(assigns),
    do: ~H"""
    <.link
      phx-click="show_details"
      phx-value-test_id={LiveViewHelpers.encrypt_id(@row.id)}
      phx-target={@target}
      class="font-semibold text-blue-600 hover:underline"
    >
      <span class="font-mono text-slate-700 text-sm">
        {Map.get(@row, @key)}
      </span>
    </.link>
    """

  defp text_cell(assigns) do
    ~H"""
    <span>{Map.get(@row, @key) || "-"}</span>
    """
  end

  defp datetime_cell(assigns) do
    ~H"""
    <span>
      {if dt = Map.get(@row, @key), do: Calendar.strftime(dt, "%d-%m-%Y %H:%M"), else: "-"}
    </span>
    """
  end

  defp status_cell(assigns) do
    ~H"""
    <span class={"inline-flex items-center px-3 py-1 rounded-full text-xs font-medium leading-4 #{status_color(Map.get(@row, @key))}"}>
      {Map.get(@row, @key) || ""}
    </span>
    """
  end

  defp price_cell(assigns) do
    ~H"""
    <span class="font-mono">
      {if price = Map.get(@row, @key), do: "#{price}", else: "-"}
    </span>
    """
  end

  defp item_text_cell(assigns) do
    ~H"""
    <span>
      {if(from = @from, do: Map.get(@row, from), else: @row)
      |> Map.get(@key) ||
        "-"}
    </span>
    """
  end

  defp status_color("Creata"), do: "bg-yellow-100 text-yellow-800"
  defp status_color("Cu rezultat"), do: "bg-green-100 text-green-800"
  defp status_color("Anulata"), do: "bg-gray-100 text-gray-800"
  defp status_color(_), do: "bg-indigo-100 text-indigo-800"

  def build_page_from_list(list) do
    count = Enum.count(list)

    %Scrivener.Page{
      entries: list,
      page_number: 1,
      page_size: if(count > 0, do: count, else: 1),
      total_entries: count,
      total_pages: 1
    }
  end

  defp edit_action_component(assigns) do
    ~H"""
    <.link
      phx-click={@row_action.event}
      phx-value-id={LiveViewHelpers.encrypt_id(Map.get(@row, @row_action.value_key))}
      class="text-blue-500 hover:text-blue-700"
      title={@row_action.title}
    >
      <.icon name="hero-pencil-solid" class="w-4 h-4" />
    </.link>
    """
  end

  defp toggle_status_action_component(assigns) do
    current_status = Map.get(assigns.row, :status)

    {action, icon, color, confirm_text} =
      case current_status do
        "Creata" ->
          {"cancel_test", "hero-x-circle", "text-red-500 hover:text-red-700",
           gettext("Are you sure you want to cancel this lab test?")}

        "Anulata" ->
          {"reactivate_test", "hero-arrow-path", "text-green-500 hover:text-green-700",
           gettext("Are you sure you want to reactivate this lab test?")}

        _ ->
          {"cancel_test", "hero-x-circle", "text-gray-400", gettext("Cannot modify this test")}
      end

    assigns =
      assign(assigns,
        action: action,
        icon: icon,
        color: color,
        confirm_text: confirm_text,
        disabled: current_status not in ["Creata", "Anulata"]
      )

    ~H"""
    <.link
      phx-click={@action}
      phx-value-id={LiveViewHelpers.encrypt_id(@row.id)}
      data-confirm={@confirm_text}
      phx-target={@target}
      class={@color}
      title={if @action == "cancel_test", do: gettext("Cancel"), else: gettext("Reactivate")}
      style={if @disabled, do: "pointer-events: none;", else: ""}
    >
      <.icon name={@icon} class="w-4 h-4" />
    </.link>
    """
  end

  defp delete_action_component(assigns) do
    ~H"""
    <.link
      phx-click="delete"
      phx-value-id={LiveViewHelpers.encrypt_id(@row.id)}
      data-confirm={gettext("Are you sure you want to delete this item?")}
      phx-target={@target}
      class="text-red-500 hover:text-red-700"
      title={gettext("Delete")}
    >
      <.icon name="hero-trash-solid" class="w-4 h-4" />
    </.link>
    """
  end
end
