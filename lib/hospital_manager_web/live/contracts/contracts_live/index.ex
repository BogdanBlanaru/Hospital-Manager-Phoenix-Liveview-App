defmodule HospitalManagerWeb.Live.Contracts.ContractsLive.Index do
  @moduledoc "The LiveView for managing Contract entries."
  use HospitalManagerWeb, :live_view

  alias HospitalManager.Contracts
  alias HospitalManager.Contracts.Contract
  alias HospitalManager.Utils.BreadcrumbHelper
  alias HospitalManager.Utils.LiveViewHelpers
  alias Phoenix.LiveView.JS

  @impl true
  def mount(params, session, socket) do
    filter_fields = [:number, :supplier_name, :contract_type_name]
    search_data = %{number: "", supplier_name: "", contract_type_name: ""}
    search_types = %{number: :string, supplier_name: :string, contract_type_name: :string}

    changeset = Ecto.Changeset.cast({search_data, search_types}, %{}, filter_fields)
    search_form = to_form(changeset, as: "search")

    socket =
      socket
      |> BreadcrumbHelper.assign_breadcrumbs(__MODULE__, :index, params)
      |> assign_new_session_values(session)
      |> assign(
        page_title: gettext("Contracts"),
        live_action: :index,
        contract: nil,
        changeset: nil,
        show_row_number: true,
        current_path: ~p"/backoffice/contracts",
        patch_return_to: ~p"/backoffice/contracts",
        supplier_search_results: [],
        contract_type_search_results: [],
        selected_supplier: nil,
        selected_contract_type: nil,
        query_params: %{},
        search_form: search_form,
        sort_by: :number,
        sort_direction: :desc
      )
      |> assign_columns_and_actions()

    {:ok, socket, temporary_assigns: [contracts: [], page: nil]}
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

    page = Contracts.list_contracts(params)

    socket =
      socket
      |> assign(
        params: params,
        page: page,
        contracts: page.entries,
        sort_by: String.to_atom(params["sort_by"] || "number"),
        sort_direction: String.to_atom(params["sort_direction"] || "desc"),
        query_params: params,
        show_row_number: true
      )
      |> assign_patch_return_to(params)
      |> assign_search_form(params)
      |> assign_columns_and_actions()
      |> set_modal_state_from_params(params)
      |> assign_page_title()

    socket =
      case socket.assigns.live_action do
        action when action in [:new, :edit] ->
          assign(socket, :form_options, build_form_options())

        _ ->
          socket
      end

    {:noreply, socket}
  end

  defp build_form_options do
    suppliers =
      HospitalManager.Suppliers.list_suppliers(%{"page_size" => 500, "page" => 1})
      |> Map.get(:entries, [])
      |> Enum.map(&{&1.name, &1.id})

    contract_types =
      HospitalManager.ContractTypes.list_contract_types(%{"page_size" => 500, "page" => 1})
      |> Map.get(:entries, [])
      |> Enum.map(&{&1.name, &1.id})

    %{suppliers: suppliers, contract_types: contract_types}
  end

  @impl true
  def handle_event("validate", %{"contract" => contract_params}, socket) do
    changeset =
      socket.assigns.contract
      |> Contracts.change_contract(contract_params, socket.assigns.current_user)
      |> Map.put(:action, :validate)

    {:noreply, assign(socket, :changeset, changeset)}
  end

  def handle_event("delete", %{"id" => id}, socket) do
    contract = Contracts.get_contract!(id)
    {:ok, _} = Contracts.delete_contract(contract, socket.assigns.current_user)

    {:noreply,
     push_patch(socket,
       to: socket.assigns.patch_return_to,
       flash: %{info: gettext("Contract deleted.")}
     )}
  end

  @impl true
  def handle_event("search", filter_params, socket) do
    params_to_keep =
      socket.assigns.query_params
      |> Map.take(["sort_by", "sort_direction", "page"])

    active_filters =
      filter_params
      |> Map.take([
        "number",
        "supplier_name",
        "contract_type_name",
        "search_inserted_by",
        "search_updated_by"
      ])
      |> Map.reject(fn {_key, value} -> value in [nil, ""] end)

    new_params =
      Map.merge(params_to_keep, active_filters)

    {:noreply, push_patch(socket, to: ~p"/backoffice/contracts?#{new_params}")}
  end

  @impl true
  def handle_event("clear_search", _, socket) do
    params_to_keep =
      socket.assigns.query_params
      |> Map.take(["sort_by", "sort_direction", "page"])

    {:noreply, push_patch(socket, to: ~p"/backoffice/contracts?#{params_to_keep}")}
  end

  @impl true
  def handle_event("sort", %{"field" => field}, socket) do
    new_sort_dir = if socket.assigns.sort_direction == :asc, do: :desc, else: :asc

    params =
      socket.assigns.query_params
      |> Map.put("sort_by", field)
      |> Map.put("sort_direction", to_string(new_sort_dir))

    {:noreply, push_patch(socket, to: ~p"/backoffice/contracts?#{params}")}
  end

  @impl true
  def handle_info({HospitalManagerWeb.Live.Components.ModalFormComponent, {:saved, item}}, socket) do
    message =
      if socket.assigns.live_action == :edit do
        gettext("Contract %{number} updated successfully.", number: item.number)
      else
        gettext("Contract %{number} created successfully.", number: item.number)
      end

    {:noreply,
     push_patch(socket,
       to: socket.assigns.patch_return_to,
       flash: %{info: message}
     )}
  end

  defp set_modal_state_from_params(socket, %{"action" => "edit", "id" => encrypted_id}) do
    case LiveViewHelpers.decrypt_id!(encrypted_id) do
      nil ->
        socket
        |> put_flash(:error, gettext("Invalid contract ID."))
        |> push_patch(to: socket.assigns.patch_return_to)

      decrypted_id ->
        contract = Contracts.get_contract!(decrypted_id)

        socket
        |> assign(
          live_action: :edit,
          contract: contract,
          changeset: Contracts.change_contract(contract, %{}, socket.assigns.current_user),
          selected_supplier: contract.supplier,
          selected_contract_type: contract.contract_type
        )
    end
  end

  defp set_modal_state_from_params(socket, %{"action" => "new"}) do
    socket
    |> assign(
      live_action: :new,
      contract: %Contract{},
      changeset: Contracts.change_contract(%Contract{}, %{}, socket.assigns.current_user),
      selected_supplier: nil,
      selected_contract_type: nil,
      supplier_search_results: [],
      contract_type_search_results: []
    )
  end

  defp set_modal_state_from_params(socket, _), do: assign(socket, live_action: :index)

  defp assign_page_title(socket) do
    title =
      case socket.assigns.live_action do
        :new -> gettext("Add Contract")
        :edit -> gettext("Edit Contract")
        _ -> gettext("Contracts")
      end

    assign(socket, page_title: title)
  end

  defp assign_search_form(socket, params) do
    filter_fields = [
      :number,
      :supplier_name,
      :contract_type_name,
      :search_inserted_by,
      :search_updated_by
    ]

    filter_data =
      Enum.into(filter_fields, %{}, fn field ->
        {field, Map.get(params, Atom.to_string(field), "")}
      end)

    types = %{
      number: :string,
      supplier_name: :string,
      contract_type_name: :string,
      search_inserted_by: :string,
      search_updated_by: :string
    }

    changeset = Ecto.Changeset.cast({filter_data, types}, filter_data, filter_fields)

    assign(socket, :search_form, to_form(changeset, as: "search"))
  end

  defp assign_new_session_values(socket, session) do
    assign_new(socket, :current_user, fn -> Map.get(session, "current_user") end)
  end

  defp assign_patch_return_to(socket, params) do
    clean_params = Map.drop(params, ["action", "id"])
    assign(socket, :patch_return_to, ~p"/backoffice/contracts?#{clean_params}")
  end

  defp assign_columns_and_actions(socket) do
    columns = [
      %{
        header: gettext("Number"),
        component: &text_cell/1,
        key: :number,
        field: "number"
      },
      %{
        header: gettext("Supplier"),
        component: &text_cell/1,
        key: [:supplier, :name],
        field: "supplier_name"
      },
      %{
        header: gettext("Contract Type"),
        component: &text_cell/1,
        key: [:contract_type, :name],
        field: "contract_type_name"
      },
      %{
        header: gettext("Start Date"),
        component: &date_cell/1,
        key: :start_date,
        field: "start_date"
      },
      %{header: gettext("End Date"), component: &date_cell/1, key: :end_date, field: "end_date"},
      %{
        header: gettext("Default"),
        component: &bool_cell/1,
        key: :is_default,
        field: "is_default"
      }
    ]

    actions = [
      %{
        component: fn assigns ->
          base_params =
            socket.assigns.query_params
            |> Map.drop(["action", "id"])

          edit_params =
            Map.merge(base_params, %{
              "action" => "edit",
              "id" => LiveViewHelpers.encrypt_id(assigns.row.id)
            })

          edit_path = ~p"/backoffice/contracts?#{edit_params}"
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
          assigns =
            assign(assigns,
              delete_event: "delete",
              row_id: assigns.row.id
            )

          ~H"""
          <.link
            phx-click={@delete_event}
            phx-value-id={@row_id}
            data-confirm={gettext("Are you sure?")}
            class="text-red-600 hover:text-red-800"
            title={gettext("Delete")}
          >
            <.icon name="hero-trash-solid" class="w-4 h-4" />
          </.link>
          """
        end
      }
    ]

    filters = [
      %{label: gettext("Number"), field: :number, placeholder: gettext("Filter by number...")},
      %{
        label: gettext("Supplier"),
        field: :supplier_name,
        placeholder: gettext("Filter by supplier name...")
      },
      %{
        label: gettext("Contract Type"),
        field: :contract_type_name,
        placeholder: gettext("Filter by type name...")
      }
    ]

    assign(socket,
      columns: columns,
      actions: actions,
      filters: filters
    )
  end

  defp text_cell(assigns) do
    ~H"""
    <span>
      {case @key do
        path when is_list(path) ->
          Enum.reduce(path, @row, fn key_part, acc ->
            if is_map(acc), do: Map.get(acc, key_part), else: acc
          end)

        key when is_atom(key) ->
          Map.get(@row, key)
      end}
    </span>
    """
  end

  defp date_cell(assigns) do
    ~H"""
    <span>
      {if date = Map.get(@row, @key), do: Calendar.strftime(date, "%d-%m-%Y"), else: "-"}
    </span>
    """
  end

  defp bool_cell(assigns) do
    ~H"""
    <%= if _value = Map.get(@row, @key) do %>
      <span class="text-green-600 font-semibold">{gettext("Yes")}</span>
    <% else %>
      <span class="text-gray-500">{gettext("No")}</span>
    <% end %>
    """
  end
end
