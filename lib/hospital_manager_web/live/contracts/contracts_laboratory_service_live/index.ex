defmodule HospitalManagerWeb.Live.Contracts.ContractsLaboratoryServicesLive.Index do
  @moduledoc "LiveView for managing Contract -> Laboratory Service assignments."
  use HospitalManagerWeb, :live_view

  alias HospitalManager.Contracts
  alias HospitalManager.Contracts.ContractLaboratoryService
  alias HospitalManager.ContractsLaboratoryServices
  alias HospitalManager.LaboratoryServicesNomenclature
  alias HospitalManager.Utils.BreadcrumbHelper
  alias HospitalManager.Utils.LiveViewHelpers
  alias Phoenix.LiveView.JS

  @impl true
  def mount(params, session, socket) do
    socket
    |> assign_new_session_values(session)
    |> BreadcrumbHelper.assign_breadcrumbs(__MODULE__, :index, params)
    |> assign(
      page_title: gettext("Contract Service Pricing"),
      live_action: :index,
      assignment: nil,
      changeset: nil,
      show_row_number: true,
      current_path: ~p"/backoffice/contracts-lab-services",
      patch_return_to: ~p"/backoffice/contracts-lab-services",
      query_params: %{},
      sort_by: :laboratory_service_name,
      sort_direction: :asc
    )
    |> assign_columns_and_actions()
    |> then(&{:ok, &1, temporary_assigns: [assignments: [], page: nil]})
  end

  @impl true
  def handle_params(params, _uri, socket) do
    live_action = get_action_from_params(params)

    page = ContractsLaboratoryServices.list_contract_laboratory_services(params)

    socket =
      socket
      |> BreadcrumbHelper.assign_breadcrumbs(__MODULE__, live_action, params)
      |> assign(
        params: params,
        page: page,
        assignments: page.entries,
        sort_by: String.to_atom(params["sort_by"] || "laboratory_service_name"),
        sort_direction: String.to_atom(params["sort_direction"] || "asc"),
        query_params: params
      )
      |> assign_patch_return_to(params)
      |> assign_search_form(params)
      |> assign_columns_and_actions()
      |> set_modal_state_from_params(params)
      |> assign_page_title()
      |> case do
        %{assigns: %{live_action: action}} = s when action in [:new, :edit] ->
          assign_form_options(s)

        s ->
          s
      end

    {:noreply, socket}
  end

  @impl true
  def handle_event("delete", %{"id" => encrypted_id}, socket) do
    with {:ok, id} <- LiveViewHelpers.decrypt_id(encrypted_id),
         assignment <- ContractsLaboratoryServices.get_contract_laboratory_service!(id),
         {:ok, _} <-
           ContractsLaboratoryServices.soft_delete_contract_laboratory_service(
             assignment,
             socket.assigns.current_user
           ) do
      {:noreply,
       push_navigate(socket,
         to: socket.assigns.patch_return_to,
         flash: %{info: gettext("Assignment deleted successfully.")}
       )}
    else
      _ ->
        {:noreply, put_flash(socket, :error, gettext("Error deleting assignment."))}
    end
  end

  @impl true
  def handle_event("search", %{"search" => search_params}, socket) do
    allowed_filter_keys = [
      "laboratory_service_name",
      "contract_number",
      "search_inserted_by",
      "search_updated_by"
    ]

    cleaned_params =
      search_params
      |> Map.take(allowed_filter_keys)
      |> Enum.reject(fn {_, v} -> v in [nil, ""] end)
      |> Map.new()

    all_params =
      socket.assigns.query_params
      |> Map.take(["sort_by", "sort_direction"])
      |> Map.merge(cleaned_params)

    {:noreply, push_patch(socket, to: ~p"/backoffice/contracts-lab-services?#{all_params}")}
  end

  @impl true
  def handle_event("clear_search", _, socket) do
    filter_keys = [
      "laboratory_service_name",
      "contract_number",
      "search_inserted_by",
      "search_updated_by"
    ]

    params = Map.drop(socket.assigns.query_params, filter_keys)
    {:noreply, push_patch(socket, to: ~p"/backoffice/contracts-lab-services?#{params}")}
  end

  @impl true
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

    {:noreply, push_patch(socket, to: ~p"/backoffice/contracts-lab-services?#{params}")}
  end

  @impl true
  def handle_event("save", %{"item" => item_params}, socket) do
    current_user = socket.assigns.current_user
    action = socket.assigns.live_action

    result =
      case action do
        :new ->
          ContractsLaboratoryServices.create_contract_laboratory_service(
            item_params,
            current_user
          )

        :edit ->
          assignment = socket.assigns.assignment

          ContractsLaboratoryServices.update_contract_laboratory_service(
            assignment,
            item_params,
            current_user
          )
      end

    case result do
      {:ok, _assignment} ->
        {:noreply,
         socket
         |> put_flash(:info, gettext("Assignment saved successfully."))
         |> push_navigate(to: socket.assigns.patch_return_to)}

      {:error, %Ecto.Changeset{} = changeset} ->
        {:noreply, assign(socket, :changeset, changeset)}
    end
  end

  defp set_modal_state_from_params(socket, %{"action" => "edit", "id" => encrypted_id}) do
    case LiveViewHelpers.decrypt_id(encrypted_id) do
      {:ok, id} ->
        assignment = ContractsLaboratoryServices.get_contract_laboratory_service!(id)
        changeset = ContractsLaboratoryServices.change_contract_laboratory_service(assignment)

        assign(socket,
          live_action: :edit,
          assignment: assignment,
          changeset: changeset
        )

      {:error, :invalid} ->
        socket
        |> put_flash(:error, gettext("Invalid assignment ID."))
        |> push_navigate(to: socket.assigns.patch_return_to)
    end
  end

  defp set_modal_state_from_params(socket, %{"action" => "new"}) do
    assign(socket,
      live_action: :new,
      assignment: %ContractLaboratoryService{},
      changeset:
        ContractsLaboratoryServices.change_contract_laboratory_service(
          %ContractLaboratoryService{}
        )
    )
  end

  defp set_modal_state_from_params(socket, _params), do: assign(socket, live_action: :index)

  defp assign_page_title(socket) do
    title =
      case socket.assigns.live_action do
        :new -> gettext("Add Assignment")
        :edit -> gettext("Edit Assignment")
        _ -> gettext("Contract Service Pricing")
      end

    assign(socket, :page_title, title)
  end

  defp assign_form_options(socket) do
    lab_services =
      LaboratoryServicesNomenclature.list_laboratory_services(%{"page_size" => 1000})
      |> Map.get(:entries, [])
      |> Enum.map(&{&1.name, &1.id})

    contracts =
      Contracts.list_contracts(%{"page_size" => 1000})
      |> Map.get(:entries, [])
      |> Enum.map(&{&1.number, &1.id})

    socket
    |> assign(:laboratory_services_list, lab_services)
    |> assign(:contracts_list, contracts)
  end

  defp assign_search_form(socket, params) do
    filter_fields = [
      :laboratory_service_name,
      :contract_number,
      :search_inserted_by,
      :search_updated_by
    ]

    filter_data =
      Enum.into(filter_fields, %{}, fn field ->
        {field, Map.get(params, Atom.to_string(field), "")}
      end)

    types = %{
      laboratory_service_name: :string,
      contract_number: :string,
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
    assign(socket, :patch_return_to, ~p"/backoffice/contracts-lab-services?#{clean_params}")
  end

  defp assign_columns_and_actions(socket) do
    query_params = socket.assigns.query_params

    columns = [
      %{
        header: gettext("Laboratory Service"),
        component: &text_cell/1,
        key: [:laboratory_service, :name],
        field: "laboratory_service_name"
      },
      %{
        header: gettext("Contract Number"),
        component: &text_cell/1,
        key: [:contract, :number],
        field: "contract_number"
      },
      %{header: gettext("Price"), component: &price_cell/1, key: :price, field: "price"}
    ]

    actions = [
      %{
        component: fn assigns ->
          encrypted_id = LiveViewHelpers.encrypt_id(assigns.row.id)
          new_params = Map.merge(query_params, %{action: "edit", id: encrypted_id})
          edit_path = ~p"/backoffice/contracts-lab-services?#{new_params}"
          assigns = assign(assigns, edit_path: edit_path)

          ~H"""
          <.link navigate={@edit_path} class="text-blue-600 hover:text-blue-800" title={gettext("Edit")}>
            <.icon name="hero-pencil-solid" class="w-4 h-4" />
          </.link>
          """
        end
      },
      %{
        component: fn assigns ->
          encrypted_id = LiveViewHelpers.encrypt_id(assigns.row.id)
          assigns = assign(assigns, encrypted_id: encrypted_id)

          ~H"""
          <.link
            phx-click="delete"
            phx-value-id={@encrypted_id}
            data-confirm={gettext("Are you sure you want to delete this assignment?")}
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
      %{
        label: gettext("Service"),
        field: :laboratory_service_name,
        placeholder: gettext("Filter by service...")
      },
      %{
        label: gettext("Contract"),
        field: :contract_number,
        placeholder: gettext("Filter by contract...")
      }
    ]

    assign(socket, columns: columns, actions: actions, filters: filters)
  end

  defp text_cell(assigns) do
    %{key: key, row: row} = assigns

    value =
      case key do
        [:laboratory_service, :name] ->
          if row.laboratory_service, do: row.laboratory_service.name, else: "-"

        [:contract, :number] ->
          if row.contract, do: row.contract.number, else: "-"

        single_key when is_atom(single_key) ->
          Map.get(row, single_key)

        _ ->
          nil
      end

    assigns = Map.put(assigns, :value, value || "-")

    ~H"""
    <span>{@value}</span>
    """
  end

  defp price_cell(assigns) do
    price = Map.get(assigns.row, assigns.key)
    formatted = if price, do: Decimal.to_string(price, :normal), else: "-"
    assigns = Map.put(assigns, :formatted, formatted)

    ~H"""
    <span>{@formatted} RON</span>
    """
  end

  defp get_action_from_params(params) do
    case params do
      %{"action" => "new"} -> :new
      %{"action" => "edit"} -> :edit
      _ -> :index
    end
  end
end
