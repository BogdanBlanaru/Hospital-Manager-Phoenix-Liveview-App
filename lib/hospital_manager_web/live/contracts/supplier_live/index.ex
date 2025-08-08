defmodule HospitalManagerWeb.Live.Contracts.SupplierLive.Index do
  @moduledoc """
  The LiveView for managing Supplier entries with CUI lookup functionality.
  """
  use HospitalManagerWeb, :live_view

  alias HospitalManager.Contracts.Supplier
  alias HospitalManager.Suppliers
  alias HospitalManager.Utils.BreadcrumbHelper
  alias HospitalManagerWeb.Live.Components.ModalFormComponent
  alias Phoenix.LiveView.JS

  @impl true
  def mount(params, session, socket) do
    socket =
      socket
      |> BreadcrumbHelper.assign_breadcrumbs(__MODULE__, :index, params)
      |> assign_new_session_values(session)
      |> assign(
        page_title: gettext("Suppliers"),
        live_action: :index,
        supplier: nil,
        changeset: nil,
        show_row_number: true,
        current_path: ~p"/backoffice/suppliers",
        patch_return_to: ~p"/backoffice/suppliers",
        cui_loading: false,
        cui_error: nil,
        api_data: nil
      )

    {:ok, socket, temporary_assigns: [suppliers: [], page: nil]}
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

    page = Suppliers.list_suppliers(params)

    socket =
      socket
      |> assign(
        page: page,
        suppliers: page.entries,
        sort_by: String.to_atom(params["sort_by"] || "name"),
        sort_direction: String.to_atom(params["sort_direction"] || "asc"),
        query_params: params
      )
      |> assign_patch_return_to(params)
      |> assign_search_form(params)
      |> assign_columns_and_actions()
      |> set_modal_state_from_params(params)
      |> assign_page_title()

    {:noreply, socket}
  end

  @impl true
  def handle_event("delete", %{"id" => id}, socket) do
    supplier = Suppliers.get_supplier!(id)
    {:ok, _} = Suppliers.delete_supplier(supplier, socket.assigns.current_user)

    socket = put_flash(socket, :info, gettext("Supplier deleted successfully."))
    {:noreply, push_patch(socket, to: socket.assigns.patch_return_to)}
  end

  @impl true
  def handle_event("search", params, socket) do
    search_params = Map.get(params, "search", params)

    cleaned_params =
      search_params
      |> Enum.filter(fn {key, _value} ->
        String.starts_with?(to_string(key), "search_") or to_string(key) in ["name", "tin"]
      end)
      |> Enum.reject(fn {_key, value} -> value in [nil, ""] end)
      |> Map.new()

    all_params =
      socket.assigns.query_params
      |> Map.take(["sort_by", "sort_direction"])
      |> Map.merge(cleaned_params)
      |> Map.put("page", 1)

    {:noreply, push_patch(socket, to: ~p"/backoffice/suppliers?#{all_params}")}
  end

  @impl true
  def handle_event("clear_search", _params, socket) do
    params = Map.take(socket.assigns.query_params, ["sort_by", "sort_direction"])
    {:noreply, push_patch(socket, to: ~p"/backoffice/suppliers?#{params}")}
  end

  def handle_event("sort", %{"field" => field}, socket) do
    new_sort_dir =
      if socket.assigns.sort_by == String.to_atom(field) and
           socket.assigns.sort_direction == :asc,
         do: :desc,
         else: :asc

    params =
      Map.merge(socket.assigns.query_params, %{
        "sort_by" => field,
        "sort_direction" => to_string(new_sort_dir)
      })

    {:noreply, push_patch(socket, to: ~p"/backoffice/suppliers?#{params}")}
  end

  @impl true
  def handle_event("cui_lookup_direct", %{"cui" => cui}, socket) do
    cui = String.trim(cui)

    if cui != "" do
      socket = assign(socket, cui_loading: true, cui_error: nil, api_data: nil)

      case Suppliers.lookup_company_by_cui(cui) do
        {:ok, company_data} ->
          updated_changeset =
            socket.assigns.supplier
            |> Suppliers.change_supplier(company_data, socket.assigns.current_user)

          socket =
            socket
            |> assign(
              cui_loading: false,
              api_data: company_data,
              cui_error: nil,
              changeset: updated_changeset
            )
            |> put_flash(:info, gettext("Company information retrieved successfully"))

          {:noreply, socket}

        {:error, reason} ->
          error_message = format_api_error(reason)

          socket =
            socket
            |> assign(cui_loading: false, cui_error: error_message, api_data: nil)
            |> put_flash(:error, error_message)

          {:noreply, socket}
      end
    else
      {:noreply, put_flash(socket, :error, gettext("Please enter a valid CUI"))}
    end
  end

  @impl true
  def handle_event("refresh_from_api", %{"id" => id}, socket) do
    supplier = Suppliers.get_supplier!(id)

    case Suppliers.refresh_supplier_from_api(supplier, socket.assigns.current_user) do
      {:ok, _updated_supplier} ->
        socket =
          socket
          |> put_flash(:info, gettext("Supplier data refreshed successfully from API"))
          |> push_patch(to: socket.assigns.patch_return_to)

        {:noreply, socket}

      {:error, reason} ->
        error_msg = format_api_error(reason)
        {:noreply, put_flash(socket, :error, error_msg)}
    end
  end

  @impl true
  def handle_info({ModalFormComponent, {:saved, _item}}, socket) do
    socket =
      socket
      |> put_flash(:info, gettext("Supplier saved successfully."))
      |> push_patch(to: socket.assigns.patch_return_to)

    {:noreply, socket}
  end

  defp set_modal_state_from_params(socket, %{"action" => "edit", "id" => id}) do
    supplier = Suppliers.get_supplier!(id)

    socket
    |> assign(
      live_action: :edit,
      supplier: supplier,
      changeset: Suppliers.change_supplier(supplier, %{}, socket.assigns.current_user)
    )
  end

  defp set_modal_state_from_params(socket, %{"action" => "new"}) do
    socket
    |> assign(
      live_action: :new,
      supplier: %Supplier{},
      changeset: Suppliers.change_supplier(%Supplier{}, %{}, socket.assigns.current_user),
      api_data: nil,
      cui_error: nil
    )
  end

  defp set_modal_state_from_params(socket, _), do: assign(socket, live_action: :index)

  defp assign_page_title(socket) do
    title =
      case socket.assigns.live_action do
        :new -> gettext("Add Supplier")
        :edit -> gettext("Edit Supplier")
        _ -> gettext("Suppliers")
      end

    assign(socket, page_title: title)
  end

  defp assign_search_form(socket, params) do
    fields_with_types = %{
      name: :string,
      tin: :string,
      search_inserted_by: :string,
      search_updated_by: :string
    }

    changeset =
      Ecto.Changeset.cast({%{}, fields_with_types}, params, Map.keys(fields_with_types))

    assign(socket, :search_form, to_form(changeset, as: "search"))
  end

  defp assign_new_session_values(socket, session) do
    assign_new(socket, :current_user, fn -> Map.get(session, "current_user") end)
  end

  defp assign_patch_return_to(socket, params) do
    clean_params = Map.drop(params, ["action", "id"])
    assign(socket, :patch_return_to, ~p"/backoffice/suppliers?#{clean_params}")
  end

  defp assign_columns_and_actions(socket) do
    columns = [
      %{header: gettext("Name"), component: &text_cell/1, key: :name, field: :name},
      %{header: gettext("TIN"), component: &text_cell/1, key: :tin, field: :tin}
    ]

    actions = [
      %{
        component: fn assigns ->
          edit_path =
            ~p"/backoffice/suppliers?#{Map.merge(socket.assigns.query_params, %{action: "edit", id: assigns.row.id})}"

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
          ~H"""
          <button
            :if={@row.api_source in ["openapi", "anaf"]}
            phx-click="refresh_from_api"
            phx-value-id={@row.id}
            class="text-green-600 hover:text-green-800 mr-2"
            title={gettext("Refresh from API")}
          >
            <.icon name="hero-arrow-path-solid" class="w-4 h-4" />
          </button>
          """
        end
      },
      %{
        component: fn assigns ->
          ~H"""
          <button
            phx-click="delete"
            phx-value-id={@row.id}
            data-confirm={gettext("Are you sure you want to delete this supplier?")}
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
        label: gettext("Filter by Name"),
        field: :name,
        placeholder: gettext("Name…")
      },
      %{
        label: gettext("Filter by TIN"),
        field: :tin,
        placeholder: gettext("TIN…")
      }
    ]

    assign(socket, columns: columns, actions: actions, filters: filters)
  end

  defp text_cell(assigns), do: ~H"<span>{Map.get(@row, @key)}</span>"

  defp format_api_error(:company_not_found), do: gettext("Company not found with this CUI")
  defp format_api_error(:invalid_cui), do: gettext("Invalid CUI format")
  defp format_api_error(:missing_api_key), do: gettext("API configuration error")
  defp format_api_error(:invalid_api_key), do: gettext("Invalid API key")

  defp format_api_error(:rate_limit_exceeded),
    do: gettext("API rate limit exceeded. Try again later.")

  defp format_api_error(:network_error),
    do: gettext("Network error. Please check your connection.")

  defp format_api_error(_), do: gettext("Failed to retrieve company information")
end
