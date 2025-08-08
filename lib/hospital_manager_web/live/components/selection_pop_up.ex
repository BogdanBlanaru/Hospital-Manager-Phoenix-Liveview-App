defmodule HospitalManagerWeb.Live.Components.SelectionPopUp do
  @moduledoc """
  A reusable LiveComponent for selecting items from large datasets with search and random preview.

  Features:
  - Supports single and multiple selection modes (via :selection_mode assign)
  - Shows random entries on open, and allows searching
  - Displays results with a customizable display template
  - Emits {:item_selected, item} for single selection, {:items_selected, [items]} for multiple
  - Integrates with parent LiveView via events and assigns
  - Designed for use with doctors, patients, or any large dataset

  Usage:
  Pass assigns:
    - :search_function (arity 3, e.g. &Doctors.search_doctors_for_selection/3)
    - :selection_mode (:single or :multiple)
    - :display_template (fn item -> ... end)
    - :on_cancel_js (JS event for closing)
    - :initial_selected_id or :initial_selected_ids
    - :title, :placeholder, :empty_message
  """
  use HospitalManagerWeb, :live_component
  use Gettext, backend: HospitalManagerWeb.Gettext

  @impl true
  def mount(socket) do
    socket =
      socket
      |> assign_defaults(socket.assigns)
      |> assign(
        query: "",
        results: [],
        selected_items: MapSet.new()
      )

    {:ok, socket}
  end

  @impl true
  def update(assigns, socket) do
    socket =
      socket
      |> assign(assigns)
      |> assign_new(:selected_item_render, fn -> nil end)
      |> assign_new(:initial_selected_id, fn -> nil end)
      |> assign_new(:initial_selected_ids, fn -> MapSet.new() end)
      |> assign_new(:placeholder, fn -> "Type to search..." end)
      |> assign_new(:selection_mode, fn -> :single end)
      |> assign_new(:empty_message, fn -> "No results found." end)
      |> assign_new(:target, fn -> self() end)
      |> assign_new(:on_cancel_js, fn -> on_cancel_js(socket) end)

    wrapped_selected_item_render =
      case socket.assigns[:selected_item_render] do
        fun when is_function(fun, 1) -> fun
        fun when is_function(fun, 2) -> fn assigns -> fun.(assigns, socket) end
        _ -> fn _ -> "" end
      end

    socket =
      assign(socket, :selected_item_render, wrapped_selected_item_render)
      |> maybe_reset_state_if_modal_opened()
      |> fetch_initial_results()

    {:ok, socket}
  end

  defp assign_defaults(socket, assigns) do
    assign(socket,
      id: assigns[:id],
      show_modal: assigns[:show_modal],
      title: assigns[:title],
      placeholder: assigns[:placeholder],
      selection_mode: assigns[:selection_mode] || :single,
      search_function: assigns[:search_function],
      display_template: assigns[:display_template],
      empty_message: assigns[:empty_message],
      target: assigns[:target] || self(),
      query: "",
      results: [],
      selected_items: MapSet.new(),
      initial_selected_id: assigns[:initial_selected_id],
      initial_selected_ids: MapSet.new(assigns[:initial_selected_ids] || []),
      on_cancel_js: on_cancel_js(socket)
    )
  end

  defp maybe_reset_state_if_modal_opened(socket) do
    # Reset query and results when modal is opened
    if socket.assigns.show_modal do
      assign(socket, query: "", results: [])
    else
      socket
    end
  end

  defp fetch_initial_results(socket) do
    if socket.assigns.show_modal && socket.assigns.query == "" && socket.assigns.results == [] do
      results = apply(socket.assigns.search_function, ["", 20])
      assign(socket, :results, results)
    else
      socket
    end
  end

  @impl true
  def handle_event("search", %{"query" => query}, socket) do
    results = apply(socket.assigns.search_function, [query, 20])

    {:noreply, assign(socket, query: query, results: results)}
  end

  @impl true
  def handle_event("select_item", %{"id" => id}, socket) do
    id = String.to_integer(id)
    selected_item = Enum.find(socket.assigns.results, fn item -> item.id == id end)

    maybe_handle_selection(selected_item, socket)
  end

  def handle_event("toggle_item_selection", %{"id" => id}, socket) do
    selected_items = socket.assigns.selected_items
    item = Enum.find(socket.assigns.results, &(&1.id == String.to_integer(id)))

    new_selected =
      if MapSet.member?(selected_items, item) do
        MapSet.delete(selected_items, item)
      else
        MapSet.put(selected_items, item)
      end

    {:noreply, assign(socket, selected_items: new_selected)}
  end

  @impl true
  def handle_event("remove_selected_item", %{"id" => id}, socket) do
    id = String.to_integer(id)

    new_selected_items =
      Enum.reduce(socket.assigns.selected_items, socket.assigns.selected_items, fn item, acc ->
        if item.id == id, do: MapSet.delete(acc, item), else: acc
      end)

    {:noreply, assign(socket, selected_items: new_selected_items)}
  end

  @impl true
  def handle_event("confirm_selection", _params, socket) do
    selected_items = MapSet.to_list(socket.assigns.selected_items)

    send(socket.assigns.target, {__MODULE__, {:items_selected, selected_items}})

    {:noreply,
     assign(socket,
       show_modal: false,
       query: "",
       results: [],
       selected_items: MapSet.new()
     )}
  end

  @impl true
  def handle_event("close_popup", _params, socket) do
    send(socket.assigns.target, {__MODULE__, :close_popup})

    {:noreply,
     assign(socket,
       show_modal: false,
       query: "",
       results: [],
       selected_items: MapSet.new()
     )}
  end

  defp on_cancel_js(socket) do
    JS.push("close_popup", target: socket.assigns[:id])
  end

  defp maybe_handle_selection(nil, socket), do: {:noreply, socket}

  defp maybe_handle_selection(
         selected_item,
         %{assigns: %{selection_mode: :single, target: target}} = socket
       ) do
    send(target, {__MODULE__, {:item_selected, selected_item}})

    socket =
      assign(socket,
        query: "",
        results: [],
        selected_items: MapSet.new()
      )

    {:noreply, socket}
  end

  defp maybe_handle_selection(selected_item, %{assigns: %{selection_mode: :multiple}} = socket) do
    new_selected_items = MapSet.put(socket.assigns.selected_items, selected_item)
    {:noreply, assign(socket, selected_items: new_selected_items)}
  end
end
