defmodule HospitalManagerWeb.Live.Components.DataGridTest do
  use ExUnit.Case, async: true

  alias HospitalManagerWeb.Live.Components.DataGrid

  import Phoenix.LiveViewTest
  import Phoenix.Component
  import HospitalManagerWeb.Live.Components.DataGrid
  import HospitalManagerWeb.CoreComponents

  defp sample_rows do
    [
      %{id: 101, name: "Alice", inserted_by: nil, updated_by: nil},
      %{id: 102, name: "Bob", inserted_by: nil, updated_by: nil}
    ]
  end

  defp simple_cols do
    [
      %{header: "Name", component: fn %{row: row} -> row.name end}
    ]
  end

  defp sample_page(opts \\ []) do
    defaults = %{
      page_number: 1,
      page_size: 10,
      total_entries: length(sample_rows()),
      total_pages: 1
    }

    Enum.into(opts, defaults)
  end

  defp default_assigns(extra) do
    base = %{
      id: "data-grid-test",
      empty: [],
      filters: [%{label: "Search Name", field: :search, placeholder: "Enter name..."}],
      form: to_form(%{"search" => ""}, as: :f),
      columns: [],
      rows: [],
      target: nil,
      sort_by: nil,
      __changed__: %{},
      actions: [],
      page: %{page_size: 10, page_number: 1, total_entries: 0, total_pages: 0},
      query_params: %{},
      row_id: fn row -> "row-#{row.id}" end,
      current_path: "/test",
      show_row_number: false,
      show_dropdown: false,
      dropdowns: [],
      sort_direction: :asc,
      on_clear_path: "/test/clear",
      on_clear_event: "clear-search"
    }

    Map.merge(base, extra)
  end

  describe "data_grid component (unit tests)" do
    test "renders basic rows and columns" do
      assigns =
        default_assigns(%{
          rows: sample_rows(),
          columns: simple_cols(),
          page: sample_page()
        })

      html = render_component(&DataGrid.data_grid/1, assigns)

      assert html =~ "Alice"
      assert html =~ "Bob"
      assert html =~ ~s|<div class="text-left">Name</div>|
      refute html =~ "Pagination"
    end

    test "renders empty slot when no rows" do
      html =
        render_component(
          fn assigns ->
            ~H"""
            <.data_grid {assigns}>
              <:empty>
                <tr class="empty-state">
                  <td colspan="100%">No Data Here</td>
                </tr>
              </:empty>
            </.data_grid>
            """
          end,
          default_assigns(%{columns: simple_cols()})
        )

      assert html =~ "No Data Here"
      assert html =~ ~s|<tr class="empty-state">|
    end

    test "renders actions and row numbers correctly" do
      assigns =
        default_assigns(%{
          rows: sample_rows(),
          columns: simple_cols(),
          page: sample_page(),
          show_row_number: true,
          actions: [
            %{
              component: fn assigns ->
                ~H"""
                <.link patch="/edit" class="text-blue-600 hover:text-blue-800" title="Edit">
                  <.icon name="hero-pencil-solid" class="w-4 h-4" />
                </.link>
                """
              end
            },
            %{
              component: fn assigns ->
                ~H"""
                <button
                  phx-click="delete"
                  phx-value-id={@row.id}
                  phx-confirm="Are you sure?"
                  class="text-red-600 hover:text-red-800"
                  title="Delete"
                >
                  <.icon name="hero-trash-solid" class="w-4 h-4" />
                </button>
                """
              end
            }
          ]
        })

      html = render_component(&DataGrid.data_grid/1, assigns)

      assert html =~ ~r/<th[^>]*>.*Actions.*#.*<\/th>/s
      assert html =~ ~r/>\s*1\s*<\/div>/
      assert html =~ ~r/>\s*2\s*<\/div>/
      assert html =~ "hero-pencil-solid"
      assert html =~ "hero-trash-solid"
      assert html =~ ~s|phx-confirm="Are you sure?"|
    end

    test "calculates row number on subsequent pages" do
      assigns =
        default_assigns(%{
          rows: sample_rows(),
          columns: simple_cols(),
          show_row_number: true,
          page: sample_page(page_number: 3, page_size: 10)
        })

      html = render_component(&DataGrid.data_grid/1, assigns)

      assert html =~ "21"
      assert html =~ "22"
    end

    test "renders sortable headers with correct icons" do
      cols = [
        %{header: "Name", field: :name, component: fn _ -> "" end},
        %{header: "Count", field: :count, component: fn _ -> "" end}
      ]

      assigns =
        default_assigns(%{
          columns: cols,
          row_id: fn _ -> nil end,
          sort_by: :name,
          sort_direction: :desc
        })

      html = render_component(&DataGrid.data_grid/1, assigns)

      assert html =~ ~s|phx-value-field="name"|
      assert html =~ "hero-chevron-down-solid"
      assert html =~ ~s|phx-value-field="count"|
      assert html =~ "hero-chevron-up-down"
    end

    test "disables previous/first on first page" do
      assigns =
        default_assigns(%{
          page: sample_page(page_number: 1, total_pages: 3, total_entries: 25)
        })

      html = render_component(&DataGrid.data_grid/1, assigns)

      assert html =~ ~r/title="First Page"[^>]*pointer-events-none opacity-50/
      assert html =~ ~r/title="Previous"[^>]*pointer-events-none opacity-50/
    end

    test "disables next/last on last page" do
      assigns =
        default_assigns(%{
          page: sample_page(page_number: 3, total_pages: 3, total_entries: 25)
        })

      html = render_component(&DataGrid.data_grid/1, assigns)

      assert html =~ ~r/title="Next"[^>]*pointer-events-none opacity-50/
      assert html =~ ~r/title="Last Page"[^>]*pointer-events-none opacity-50/
    end

    test "renders filter bar" do
      filters = [%{label: "Search Name", field: :search, placeholder: "Enter name..."}]
      form = to_form(%{"search" => ""}, as: :f)

      assigns =
        default_assigns(%{
          form: form,
          filters: filters,
          on_clear_path: "/test/clear",
          on_clear_event: "clear-search"
        })

      html = render_component(&DataGrid.data_grid/1, assigns)

      assert html =~ "Search Name"
      assert html =~ ~s|name="f[search]"|
      assert html =~ ~s|placeholder="Enter name..."|
      assert html =~ ~s|phx-debounce="300"|
      assert html =~ ~s|href="/test/clear"|
      assert html =~ ~s|phx-click="clear-search"|
      assert html =~ "hero-x-circle-solid"
    end
  end
end
