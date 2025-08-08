defmodule HospitalManagerWeb.HospitalisationLive.Show.MedicationLogsTab do
  @moduledoc """
  A LiveComponent that renders the medication logs for a specific hospitalisation.
  It handles listing logs, viewing the details of a single log (including its items),
  and provides the user actions to create new logs or add drugs to an existing log.
  """
  use HospitalManagerWeb, :live_component
  use Gettext, backend: HospitalManagerWeb.Gettext

  alias HospitalManager.MedicationLogs
  alias HospitalManager.Utils.LiveViewHelpers
  alias HospitalManager.Utils.SelectOptions

  @impl true
  def mount(socket) do
    {:ok,
     socket
     |> assign(
       page: nil,
       view_mode: :list,
       selected_log: nil,
       sort_by: :inserted_at,
       sort_direction: :desc,
       query_params: %{},
       search_form: to_form(%{}, as: "search"),
       filters: text_filters(),
       dropdowns: dropdown_filters(),
       items_page: nil,
       items_query_params: %{},
       items_sort_by: :drug_name,
       items_sort_direction: :asc,
       items_search_form: to_form(%{}, as: "items_search"),
       items_filters: items_text_filters(),
       patch_return_to: "#"
     )}
  end

  @impl true
  def update(assigns, socket) do
    socket = assign(socket, assigns)

    should_refresh =
      is_nil(socket.assigns.page) or Map.get(assigns, :command) == :refresh

    if should_refresh do
      socket
      |> refetch_data()
      |> then(&{:ok, &1})
    else
      {:ok, socket}
    end
  end

  defp refetch_data(socket) do
    case socket.assigns.view_mode do
      :list ->
        page =
          MedicationLogs.list_medication_logs(
            socket.assigns.hospitalisation.id,
            socket.assigns.query_params
          )

        assign(socket, page: page)

      :details ->
        log = MedicationLogs.get_medication_log!(socket.assigns.selected_log.id)

        items_page =
          MedicationLogs.list_log_items(
            log.id,
            socket.assigns.items_query_params
          )

        assign(socket, selected_log: log, items_page: items_page)
    end
  end

  # --- Event Handling ---
  @impl true
  def handle_event("show_details", %{"log_id" => encrypted_log_id}, socket) do
    log_id = LiveViewHelpers.decrypt_id!(encrypted_log_id)
    log = MedicationLogs.get_medication_log!(log_id)
    items_page = MedicationLogs.list_log_items(log.id, socket.assigns.items_query_params)

    {:noreply, assign(socket, view_mode: :details, selected_log: log, items_page: items_page)}
  end

  @impl true
  def handle_event("show_list", _, socket) do
    page =
      MedicationLogs.list_medication_logs(
        socket.assigns.hospitalisation.id,
        socket.assigns.query_params
      )

    {:noreply, assign(socket, view_mode: :list, selected_log: nil, page: page)}
  end

  @impl true
  def handle_event("delete", %{"id" => encrypted_item_id}, socket) do
    item_id = LiveViewHelpers.decrypt_id!(encrypted_item_id)
    item_to_delete = MedicationLogs.get_log_item!(item_id)

    case MedicationLogs.delete_log_item(item_to_delete) do
      {:ok, _} ->
        socket
        |> put_flash(:info, gettext("Item removed from log."))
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
        handle_sort_logs(socket, field_str)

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
      MedicationLogs.list_medication_logs(socket.assigns.hospitalisation.id, new_query_params)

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

    page = MedicationLogs.list_log_items(socket.assigns.selected_log.id, new_query_params)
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
      MedicationLogs.list_medication_logs(socket.assigns.hospitalisation.id, query_params)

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
    page = MedicationLogs.list_log_items(socket.assigns.selected_log.id, query_params)

    {:noreply,
     socket
     |> assign(
       items_page: page,
       items_query_params: query_params,
       items_search_form: to_form(%{}, as: "items_search"),
       items_sort_by: :drug_name,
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
          MedicationLogs.list_medication_logs(
            socket.assigns.hospitalisation.id,
            new_query_params
          )

        {:noreply, assign(socket, page: new_page, query_params: new_query_params)}

      :details ->
        new_items_query_params = Map.put(socket.assigns.items_query_params, "page", page)

        new_items_page =
          MedicationLogs.list_log_items(socket.assigns.selected_log.id, new_items_query_params)

        {:noreply,
         assign(socket,
           items_page: new_items_page,
           items_query_params: new_items_query_params
         )}
    end
  end

  # --- Private Helpers ---

  defp handle_sort_logs(socket, field_str) do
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
      MedicationLogs.list_medication_logs(socket.assigns.hospitalisation.id, new_query_params)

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
      MedicationLogs.list_log_items(socket.assigns.selected_log.id, new_query_params)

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
        label: gettext("Number"),
        field: :search_number,
        placeholder: gettext("Number..."),
        type: "text"
      }
    ]
  end

  defp dropdown_filters do
    [
      %{
        label: gettext("Type"),
        field: :search_type,
        options: [
          {gettext("All Types"), ""} | SelectOptions.translated_medication_log_type_options()
        ]
      },
      %{
        label: gettext("Status"),
        field: :search_status,
        options: [
          {gettext("All Statuses"), ""}
          | SelectOptions.translated_medication_log_status_options()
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
        label: gettext("Consumable Name"),
        field: :search_name,
        placeholder: gettext("Name..."),
        type: "text"
      }
    ]
  end

  defp log_list_columns(target_pid) do
    [
      %{
        header: gettext("Number"),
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
      %{header: gettext("Type"), component: &text_cell/1, key: :type, field: :type},
      %{header: gettext("Status"), component: &status_cell/1, key: :status, field: :status},
      %{header: gettext("Doctor"), component: &doctor_cell/1, key: :doctor}
    ]
  end

  defp log_list_actions do
    [
      %{
        component: &edit_action_component/1,
        event: "edit_log",
        value_key: :id,
        title: gettext("Edit")
      }
    ]
  end

  defp log_items_columns do
    [
      %{
        header: gettext("Code"),
        component: &item_text_cell/1,
        key: :drug_code,
        from: :pharmacy_item,
        field: :drug_code
      },
      %{
        header: gettext("Consumable"),
        component: &item_text_cell/1,
        key: :drug_name,
        from: :pharmacy_item,
        td_class: "px-2 py-1.5 font-medium text-gray-800",
        field: :drug_name
      },
      %{
        header: gettext("Concentration"),
        component: &item_text_cell/1,
        key: :drug_concentration,
        from: :pharmacy_item,
        field: :drug_concentration
      },
      %{
        header: gettext("Requested"),
        component: &text_cell/1,
        key: :requested_quantity,
        td_class: "px-2 py-1.5 font-semibold",
        field: :requested_quantity
      },
      %{
        header: gettext("Issued"),
        component: &text_cell/1,
        key: :issued_quantity,
        td_class: "px-2 py-1.5 font-semibold",
        field: :issued_quantity
      },
      %{header: gettext("Notes"), component: &text_cell/1, key: :notes, field: :notes}
    ]
  end

  defp log_items_actions do
    [
      %{
        component: &edit_action_component/1,
        event: "edit_log_item",
        value_key: :id,
        title: gettext("Edit")
      },
      %{
        component: &delete_action_component/1
      }
    ]
  end

  defp link_cell(assigns),
    do: ~H"""
    <.link
      phx-click="show_details"
      phx-value-log_id={LiveViewHelpers.encrypt_id(@row.id)}
      phx-target={@target}
      class="font-semibold text-blue-600 hover:underline"
    >
      <span class="font-mono bg-slate-100 text-slate-700 px-2 py-1 rounded-md text-sm">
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
      {if dt = Map.get(@row, @key), do: Calendar.strftime(dt, "%Y-%m-%d %H:%M"), else: "-"}
    </span>
    """
  end

  defp status_cell(assigns) do
    ~H"""
    <span class={"inline-flex items-center px-3 py-1 rounded-full text-xs font-medium leading-4 #{status_color(Map.get(@row, @key))}"}>
      {Phoenix.Naming.humanize(Map.get(@row, @key) || "")}
    </span>
    """
  end

  defp doctor_cell(assigns) do
    ~H"""
    <span>{@row.doctor && @row.doctor.medical_doctor && @row.doctor.medical_doctor.full_name}</span>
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

  defp status_color("Draft"), do: "bg-yellow-100 text-yellow-800"
  defp status_color("Issued"), do: "bg-blue-100 text-blue-800"
  defp status_color("Completed"), do: "bg-green-100 text-green-800"
  defp status_color("Cancelled"), do: "bg-gray-100 text-gray-800"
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

  # Action Components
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
