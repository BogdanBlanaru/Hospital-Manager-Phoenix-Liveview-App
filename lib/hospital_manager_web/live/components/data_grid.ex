defmodule HospitalManagerWeb.Live.Components.DataGrid do
  use Gettext, backend: HospitalManagerWeb.Gettext
  use Phoenix.Component

  import HospitalManagerWeb.CoreComponents

  @moduledoc """
  Renders a reusable data grid table with integrated filtering and pagination.
  """

  attr :rows, :list, required: true
  attr :columns, :list, required: true
  attr :row_id, :fun, required: true
  attr :id, :string, default: "data-grid"
  attr :show_row_number, :boolean, default: false
  attr :actions, :list, default: [], doc: "A list of actions"
  attr :sort_by, :atom, default: nil, doc: "The field the data is currently sorted by."
  attr :sort_direction, :atom, default: :asc, doc: "The direction of the sort (:asc or :desc)."
  attr :target, :any, default: nil, doc: "The LiveView target for sort events."

  attr :form, :any, doc: "The form for the filter inputs."
  attr :filters, :list, default: [], doc: "The list of filters to render."
  attr :on_clear_path, :string, doc: "The path for the clear search link."
  attr :on_clear_event, :string, doc: "The event for the clear search link."
  attr :page, :any, required: true, doc: "The pagination struct from Scrivener or similar."
  attr :current_path, :string, required: true, doc: "The current path for pagination links."
  attr :query_params, :map, default: %{}, doc: "Query params for pagination links."
  attr :show_dropdown, :boolean, default: false
  attr :dropdowns, :list, default: []
  slot :empty

  def data_grid(assigns) do
    standard_columns = [
      %{
        header: gettext("Inserted by"),
        component: &inserted_by_cell/1,
        field: :inserted_by,
        th_class: "px-2 py-2"
      },
      %{
        header: gettext("Updated by"),
        component: &updated_by_cell/1,
        field: :updated_by,
        th_class: "px-2 py-2"
      }
    ]

    assigns =
      assigns
      |> assign(:columns, assigns.columns ++ standard_columns)

    ~H"""
    <div class="shadow-md rounded-md">
      <%= if @filters != [] && @form do %>
        <.filter_bar
          id={"#{@id}-filter-bar"}
          form={@form}
          filters={@filters}
          on_clear_path={@on_clear_path}
          on_clear_event={@on_clear_event}
          show_dropdown={@show_dropdown}
          dropdowns={@dropdowns}
          target={@target}
        />
      <% end %>

      <div id={@id} class="overflow-x-auto rounded-b-md">
        <table class="min-w-full divide-y divide-gray-200">
          <thead class="bg-blue-600 text-white text-xs font-medium">
            <tr>
              <%= if @actions != [] or @show_row_number do %>
                <th scope="col" class="sticky left-0 bg-blue-600 z-10">
                  <div class="flex items-center divide-x divide-blue-500">
                    <%= if @actions != [] do %>
                      <div class="w-16 px-2 py-2 text-left">{gettext("Actions")}</div>
                    <% end %>
                    <%= if @show_row_number do %>
                      <div class="px-2 py-2 text-left">#</div>
                    <% end %>
                  </div>
                </th>
              <% end %>

              <%= for col <- @columns do %>
                <.sortable_header
                  col={col}
                  sort_by={@sort_by}
                  sort_direction={@sort_direction}
                  target={@target}
                />
              <% end %>
            </tr>
          </thead>
          <tbody class="bg-white divide-y divide-gray-200">
            <%= if Enum.empty?(@rows) do %>
              {render_slot(@empty)}
            <% else %>
              <%= for {row, index} <- Enum.with_index(@rows) do %>
                <tr id={@row_id.(row)} class="text-xs hover:bg-gray-50 group">
                  <%= if @actions != [] or @show_row_number do %>
                    <td class="sticky left-0 bg-white group-hover:bg-gray-50 z-10">
                      <div class="flex items-center divide-x divide-gray-200 h-full">
                        <%= if @actions != [] do %>
                          <div class="flex items-center min-w-[90px] max-w-[120px] whitespace-nowrap justify-center text-sm font-medium space-x-2 px-2 py-1.5">
                            <%= for row_action <- @actions do %>
                              <% action_assigns = %{
                                row_action: row_action,
                                row: row,
                                page: @page,
                                target: @target
                              } %>
                              <.render_action {action_assigns} />
                            <% end %>
                          </div>
                        <% end %>
                        <%= if @show_row_number do %>
                          <div class="flex items-center px-2 py-1.5 text-gray-500">
                            {index + 1 + ((@page && @page.page_size * (@page.page_number - 1)) || 0)}
                          </div>
                        <% end %>
                      </div>
                    </td>
                  <% end %>

                  <%= for col <- @columns do %>
                    <% cell_assigns = Map.merge(col, %{row: row}) %>
                    <td class={col[:td_class] || "px-2 py-1.5"}>
                      {col.component.(cell_assigns)}
                    </td>
                  <% end %>
                </tr>
              <% end %>
            <% end %>
          </tbody>
        </table>
      </div>

      <%= if @page && @page.total_pages > 1 do %>
        <.pagination
          page={@page}
          current_path={@current_path}
          query_params={@query_params}
          target={@target}
        />
      <% end %>
    </div>
    """
  end

  attr :id, :string, required: true
  attr :form, :any, required: true
  attr :filters, :list, default: []
  attr :on_clear_path, :string, required: true
  attr :on_clear_event, :string, required: true
  attr :show_dropdown, :boolean, default: false
  attr :dropdowns, :list, default: []
  attr :target, :any, default: nil

  def filter_bar(assigns) do
    standard_filters = [
      %{
        label: gettext("Inserted by"),
        field: :search_inserted_by,
        placeholder: gettext("User...")
      },
      %{
        label: gettext("Updated by"),
        field: :search_updated_by,
        placeholder: gettext("User...")
      }
    ]

    assigns =
      assigns
      |> assign(:filters, assigns.filters ++ standard_filters)

    ~H"""
    <div class="bg-blue-600 p-2 rounded-t-md">
      <div class="flex flex-row items-end gap-x-4 text-white text-xs font-medium w-full">
        <div class="flex flex-1 flex-row gap-x-4">
          <%= for filter <- @filters do %>
            <div class="flex flex-col flex-1 min-w-0">
              <label class="mb-1 truncate">{filter.label}</label>
              <.input
                field={@form[filter.field]}
                type={Map.get(filter, :type, "text")}
                placeholder={filter.placeholder}
                class="!py-1 !text-xs !rounded-sm text-gray-800 w-full"
                phx-debounce="300"
              />
            </div>
          <% end %>

          <%= for dd <- @dropdowns do %>
            <div class="flex flex-col flex-1 min-w-0 text-gray-800">
              <label class="mb-1 truncate text-white">{dd.label}</label>
              <.input
                field={@form[dd.field]}
                type="select"
                options={dd.options}
                class="!py-1 !text-xs !rounded-sm text-gray-800 w-full"
                phx-debounce="0"
              />
            </div>
          <% end %>
        </div>

        <%!-- Actions --%>
        <div class="flex items-end pb-1 flex-shrink-0">
          <%= if @on_clear_path && @on_clear_path != "#" do %>
            <.link
              patch={@on_clear_path}
              phx-click={@on_clear_event}
              phx-target={@target}
              class="p-1.5 text-white hover:text-gray-200 bg-gray-500 hover:bg-gray-600 rounded-sm"
              title={gettext("Clear Search")}
            >
              <.icon name="hero-x-circle-solid" class="w-3 h-3" />
            </.link>
          <% else %>
            <.button
              type="button"
              phx-click={@on_clear_event}
              phx-target={@target}
              class="p-1.5 text-white hover:text-gray-200 bg-gray-500 hover:bg-gray-600 rounded-sm"
              title={gettext("Clear Search")}
            >
              <.icon name="hero-x-circle-solid" class="w-3 h-3" />
            </.button>
          <% end %>
        </div>
      </div>
    </div>
    """
  end

  defp pagination(assigns) do
    ~H"""
    <nav
      aria-label="Pagination"
      class="flex items-center justify-between border-t border-gray-200 bg-white px-4 py-3 sm:px-6 rounded-b-md"
    >
      <div class="flex-1 flex justify-between sm:hidden">
        <%= if @current_path != "#" do %>
          <%!-- Mobile Pagination (simple prev/next) for LiveViews --%>
          <%= if @page.page_number > 1 do %>
            <.link
              patch={@current_path <> "?" <> URI.encode_query(Map.merge(@query_params, %{"page" => @page.page_number - 1}))}
              class="relative inline-flex items-center rounded-md border border-gray-300 bg-white px-4 py-2 text-sm font-medium text-gray-700 hover:bg-gray-50"
            >
              {gettext("Previous")}
            </.link>
          <% else %>
            <span class="relative inline-flex items-center rounded-md border border-gray-300 bg-white px-4 py-2 text-sm font-medium text-gray-400 cursor-not-allowed">
              {gettext("Previous")}
            </span>
          <% end %>
          <%= if @page.page_number < @page.total_pages do %>
            <.link
              patch={@current_path <> "?" <> URI.encode_query(Map.merge(@query_params, %{"page" => @page.page_number + 1}))}
              class="relative ml-3 inline-flex items-center rounded-md border border-gray-300 bg-white px-4 py-2 text-sm font-medium text-gray-700 hover:bg-gray-50"
            >
              {gettext("Next")}
            </.link>
          <% else %>
            <span class="relative ml-3 inline-flex items-center rounded-md border border-gray-300 bg-white px-4 py-2 text-sm font-medium text-gray-400 cursor-not-allowed">
              {gettext("Next")}
            </span>
          <% end %>
        <% else %>
          <%!-- Mobile Pagination (simple prev/next) for LiveComponents --%>
          <.button
            type="button"
            phx-click="paginate"
            phx-value-page={@page.page_number - 1}
            phx-target={@target}
            disabled={@page.page_number <= 1}
            class="relative inline-flex items-center rounded-md border border-gray-300 bg-white px-4 py-2 text-sm font-medium text-gray-700 hover:bg-gray-50"
          >
            {gettext("Previous")}
          </.button>
          <.button
            type="button"
            phx-click="paginate"
            phx-value-page={@page.page_number + 1}
            phx-target={@target}
            disabled={@page.page_number >= @page.total_pages}
            class="relative ml-3 inline-flex items-center rounded-md border border-gray-300 bg-white px-4 py-2 text-sm font-medium text-gray-700 hover:bg-gray-50"
          >
            {gettext("Next")}
          </.button>
        <% end %>
      </div>

      <div class="hidden sm:flex-1 sm:flex sm:items-center sm:justify-between">
        <div>
          <p class="text-sm text-gray-700">
            {gettext("Showing page")} <span class="font-medium">{@page.page_number}</span>
            {gettext("of")} <span class="font-medium">{@page.total_pages}</span>
            (<span class="font-medium">{@page.total_entries}</span> {gettext("results")})
          </p>
        </div>
        <div>
          <div class="isolate inline-flex -space-x-px rounded-md shadow-sm" aria-label="Pagination">
            <%= if @current_path != "#" do %>
              <%!-- Desktop navigation links for LiveViews --%>
              <%!-- First Page --%>
              <.link
                patch={@current_path <> "?" <> URI.encode_query(Map.merge(@query_params, %{"page" => 1}))}
                class={"relative inline-flex items-center rounded-l-md px-2 py-2 text-gray-400 ring-1 ring-inset ring-gray-300 hover:bg-gray-50 #{if @page.page_number <= 1, do: "pointer-events-none opacity-50"}"}
                title={gettext("First Page")}
              >
                <span class="sr-only">{gettext("First")}</span>
                <.icon name="hero-chevron-double-left-solid" class="h-5 w-5" />
              </.link>
              <%!-- Previous Page --%>
              <.link
                patch={@current_path <> "?" <> URI.encode_query(Map.merge(@query_params, %{"page" => @page.page_number - 1}))}
                class={"relative inline-flex items-center px-2 py-2 text-gray-400 ring-1 ring-inset ring-gray-300 hover:bg-gray-50 #{if @page.page_number <= 1, do: "pointer-events-none opacity-50"}"}
                title={gettext("Previous")}
              >
                <span class="sr-only">{gettext("Previous")}</span>
                <.icon name="hero-chevron-left-solid" class="h-5 w-5" />
              </.link>
              <%!-- Page Numbers --%>
              <%= for i <- max(1, @page.page_number - 2)..min(@page.total_pages, @page.page_number + 2) do %>
                <.link
                  patch={@current_path <> "?" <> URI.encode_query(Map.merge(@query_params, %{"page" => i}))}
                  class={
                    "relative inline-flex items-center px-4 py-2 text-sm font-semibold " <>
                      if i == @page.page_number,
                        do: "z-10 bg-blue-600 text-white focus-visible:outline-blue-600",
                        else: "text-gray-900 ring-1 ring-inset ring-gray-300 hover:bg-gray-50"
                  }
                >
                  {i}
                </.link>
              <% end %>
              <%!-- Next Page --%>
              <.link
                patch={@current_path <> "?" <> URI.encode_query(Map.merge(@query_params, %{"page" => @page.page_number + 1}))}
                class={"relative inline-flex items-center px-2 py-2 text-gray-400 ring-1 ring-inset ring-gray-300 hover:bg-gray-50 #{if @page.page_number >= @page.total_pages, do: "pointer-events-none opacity-50"}"}
                title={gettext("Next")}
              >
                <span class="sr-only">{gettext("Next")}</span>
                <.icon name="hero-chevron-right-solid" class="h-5 w-5" />
              </.link>
              <%!-- Last Page --%>
              <.link
                patch={@current_path <> "?" <> URI.encode_query(Map.merge(@query_params, %{"page" => @page.total_pages}))}
                class={"relative inline-flex items-center rounded-r-md px-2 py-2 text-gray-400 ring-1 ring-inset ring-gray-300 hover:bg-gray-50 #{if @page.page_number >= @page.total_pages, do: "pointer-events-none opacity-50"}"}
                title={gettext("Last Page")}
              >
                <span class="sr-only">{gettext("Last")}</span>
                <.icon name="hero-chevron-double-right-solid" class="h-5 w-5" />
              </.link>
            <% else %>
              <%!-- First Page --%>
              <.button
                type="button"
                phx-click="paginate"
                phx-value-page={1}
                phx-target={@target}
                disabled={@page.page_number <= 1}
                class="relative inline-flex items-center rounded-l-md px-2 py-2 text-gray-400 ring-1 ring-inset ring-gray-300 hover:bg-gray-50"
              >
                <span class="sr-only">{gettext("First")}</span>
                <.icon name="hero-chevron-double-left-solid" class="h-5 w-5" />
              </.button>
              <%!-- Previous Page --%>
              <.button
                type="button"
                phx-click="paginate"
                phx-value-page={@page.page_number - 1}
                phx-target={@target}
                disabled={@page.page_number <= 1}
                class="relative inline-flex items-center px-2 py-2 text-gray-400 ring-1 ring-inset ring-gray-300 hover:bg-gray-50"
              >
                <span class="sr-only">{gettext("Previous")}</span>
                <.icon name="hero-chevron-left-solid" class="h-5 w-5" />
              </.button>
              <%!-- Page Numbers --%>
              <%= for i <- max(1, @page.page_number - 2)..min(@page.total_pages, @page.page_number + 2) do %>
                <.button
                  type="button"
                  phx-click="paginate"
                  phx-value-page={i}
                  phx-target={@target}
                  disabled={i == @page.page_number}
                  class={
                    "relative inline-flex items-center px-4 py-2 text-sm font-semibold " <>
                      if i == @page.page_number,
                        do: "z-10 bg-blue-600 text-white focus-visible:outline-blue-600",
                        else: "text-gray-900 ring-1 ring-inset ring-gray-300 hover:bg-gray-50"
                  }
                >
                  {i}
                </.button>
              <% end %>
              <%!-- Next Page --%>
              <.button
                type="button"
                phx-click="paginate"
                phx-value-page={@page.page_number + 1}
                phx-target={@target}
                disabled={@page.page_number >= @page.total_pages}
                class="relative inline-flex items-center px-2 py-2 text-gray-400 ring-1 ring-inset ring-gray-300 hover:bg-gray-50"
              >
                <span class="sr-only">{gettext("Next")}</span>
                <.icon name="hero-chevron-right-solid" class="h-5 w-5" />
              </.button>
              <%!-- Last Page --%>
              <.button
                type="button"
                phx-click="paginate"
                phx-value-page={@page.total_pages}
                phx-target={@target}
                disabled={@page.page_number >= @page.total_pages}
                class="relative inline-flex items-center rounded-r-md px-2 py-2 text-gray-400 ring-1 ring-inset ring-gray-300 hover:bg-gray-50"
              >
                <span class="sr-only">{gettext("Last")}</span>
                <.icon name="hero-chevron-double-right-solid" class="h-5 w-5" />
              </.button>
            <% end %>
          </div>
        </div>
      </div>
    </nav>
    """
  end

  defp sortable_header(assigns) do
    ~H"""
    <th scope="col" class={@col[:th_class] || "px-2 py-2"}>
      <%= if @col[:field] do %>
        <.link
          phx-click="sort"
          phx-value-field={@col.field}
          phx-target={@target}
          class="flex items-center space-x-1 group whitespace-nowrap"
        >
          <span class="text-left">{@col.header}</span>
          <span class="relative">
            <%= if @sort_by == @col.field do %>
              <.icon
                name={
                  if @sort_direction == :asc,
                    do: "hero-chevron-up-solid",
                    else: "hero-chevron-down-solid"
                }
                class="w-4 h-4"
              />
            <% else %>
              <.icon
                name="hero-chevron-up-down"
                class="w-4 h-4 text-blue-300 opacity-50 group-hover:opacity-100"
              />
            <% end %>
          </span>
        </.link>
      <% else %>
        <div class="text-left">{@col.header}</div>
      <% end %>
    </th>
    """
  end

  defp render_action(assigns) do
    if Map.has_key?(assigns.row_action, :component) do
      assigns =
        if Map.has_key?(assigns.row_action, :path_fun) do
          path = assigns.row_action.path_fun.(assigns.row, assigns.page)
          Map.put(assigns, :path, path)
        else
          assigns
        end

      assigns.row_action.component.(assigns)
    else
      ~H"""
      <span class="text-gray-400" title="Invalid action - please use component format">
        <.icon name="hero-question-mark-circle" class="w-4 h-4" />
      </span>
      """
    end
  end

  defp inserted_by_cell(assigns) do
    ~H"""
    <span>
      {case Map.get(@row, :inserted_by) do
        nil ->
          "-"

        user when is_map(user) ->
          case {Map.get(user, :first_name), Map.get(user, :last_name)} do
            {nil, nil} -> Map.get(user, :email, "-")
            {first, nil} -> first
            {nil, last} -> last
            {first, last} -> "#{first} #{last}"
          end

        _ ->
          "-"
      end}
    </span>
    """
  end

  defp updated_by_cell(assigns) do
    ~H"""
    <span>
      {case Map.get(@row, :updated_by) do
        nil ->
          "-"

        user when is_map(user) ->
          case {Map.get(user, :first_name), Map.get(user, :last_name)} do
            {nil, nil} -> Map.get(user, :email, "-")
            {first, nil} -> first
            {nil, last} -> last
            {first, last} -> "#{first} #{last}"
          end

        _ ->
          "-"
      end}
    </span>
    """
  end
end
