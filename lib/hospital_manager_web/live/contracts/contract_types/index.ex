defmodule HospitalManagerWeb.Live.Contracts.ContractTypes.Index do
  @moduledoc """
  The LiveView for managing Contract Type entries.
  """
  use HospitalManagerWeb, :live_view

  alias HospitalManager.Contracts.ContractType
  alias HospitalManager.ContractTypes
  alias HospitalManager.Utils.BreadcrumbHelper
  alias HospitalManager.Utils.LiveViewHelpers
  alias HospitalManagerWeb.Live.Components.ModalFormComponent
  alias Phoenix.LiveView.JS

  @impl true
  def mount(params, session, socket) do
    socket =
      socket
      |> BreadcrumbHelper.assign_breadcrumbs(__MODULE__, :index, params)
      |> assign_new_session_values(session)
      |> assign(
        page_title: gettext("Contract Types"),
        live_action: :index,
        contract_type: nil,
        changeset: nil,
        show_row_number: true,
        current_path: ~p"/backoffice/contract-types",
        patch_return_to: ~p"/backoffice/contract-types"
      )

    {:ok, socket, temporary_assigns: [contract_types: [], page: nil]}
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

    page = ContractTypes.list_contract_types(params, preloads: [:inserted_by, :updated_by])

    socket =
      socket
      |> assign(
        page: page,
        contract_types: page.entries,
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
  def handle_event("delete", %{"id" => encrypted_id}, socket) do
    case LiveViewHelpers.decrypt_id(encrypted_id) do
      {:ok, id} ->
        contract_type = ContractTypes.get_contract_type!(id)
        {:ok, _} = ContractTypes.delete_contract_type(contract_type, socket.assigns.current_user)

        socket = put_flash(socket, :info, gettext("Contract type deleted successfully."))
        {:noreply, push_patch(socket, to: socket.assigns.patch_return_to)}

      {:error, :invalid} ->
        socket = put_flash(socket, :error, gettext("Something went wrong. Please try again."))
        {:noreply, push_patch(socket, to: socket.assigns.patch_return_to)}
    end
  end

  def handle_event("search", search_params, socket) do
    cleaned_params =
      search_params
      |> Enum.map(fn
        {"code", value} -> {"code", value}
        {"name", value} -> {"name", value}
        {key, value} when key in ["search_inserted_by", "search_updated_by"] -> {key, value}
        {_key, _value} -> nil
      end)
      |> Enum.reject(fn
        nil -> true
        {_key, value} -> value in [nil, ""]
      end)
      |> Map.new()

    all_params =
      socket.assigns.query_params
      |> Map.take(["sort_by", "sort_direction"])
      |> Map.merge(cleaned_params)
      |> Map.put("page", 1)

    {:noreply, push_patch(socket, to: ~p"/backoffice/contract-types?#{all_params}")}
  end

  def handle_event("clear_search", _, socket) do
    params = Map.take(socket.assigns.query_params, ["sort_by", "sort_direction"])
    {:noreply, push_patch(socket, to: ~p"/backoffice/contract-types?#{params}")}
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

    {:noreply, push_patch(socket, to: ~p"/backoffice/contract-types?#{params}")}
  end

  @impl true
  def handle_info({ModalFormComponent, {:saved, _item}}, socket) do
    socket =
      socket
      |> put_flash(:info, gettext("Contract Type saved successfully."))
      |> push_patch(to: socket.assigns.patch_return_to)

    {:noreply, socket}
  end

  defp set_modal_state_from_params(socket, %{"action" => action, "id" => encrypted_id})
       when action in ["edit"] do
    case LiveViewHelpers.decrypt_id(encrypted_id) do
      {:ok, id} ->
        contract_type = ContractTypes.get_contract_type!(id)

        socket
        |> assign(
          live_action: :edit,
          contract_type: contract_type,
          changeset:
            ContractTypes.change_contract_type(contract_type, %{}, socket.assigns.current_user)
        )

      {:error, :invalid} ->
        socket
        |> put_flash(:error, gettext("Something went wrong. Please try again."))
        |> push_patch(to: ~p"/backoffice/contract-types")
    end
  end

  defp set_modal_state_from_params(socket, %{"action" => "new"}) do
    socket
    |> assign(
      live_action: :new,
      contract_type: %ContractType{},
      changeset:
        ContractTypes.change_contract_type(%ContractType{}, %{}, socket.assigns.current_user)
    )
  end

  defp set_modal_state_from_params(socket, _), do: assign(socket, live_action: :index)

  defp assign_page_title(socket) do
    title =
      case socket.assigns.live_action do
        :new -> gettext("Add Contract Type")
        :edit -> gettext("Edit Contract Type")
        _ -> gettext("Contract Types")
      end

    assign(socket, page_title: title)
  end

  defp assign_search_form(socket, params) do
    fields_with_types = %{
      code: :string,
      name: :string,
      search_inserted_by: :string,
      search_updated_by: :string
    }

    atom_keyed_params =
      fields_with_types
      |> Map.keys()
      |> Enum.reduce(%{}, fn field, acc ->
        string_key = Atom.to_string(field)
        value = Map.get(params, string_key, "")
        Map.put(acc, field, value)
      end)

    changeset =
      Ecto.Changeset.cast(
        {%{}, fields_with_types},
        atom_keyed_params,
        Map.keys(fields_with_types)
      )

    assign(socket, :search_form, to_form(changeset, as: "search"))
  end

  defp assign_new_session_values(socket, session) do
    assign_new(socket, :current_user, fn -> Map.get(session, "current_user") end)
  end

  defp assign_patch_return_to(socket, params) do
    clean_params = Map.drop(params, ["action", "id"])
    assign(socket, :patch_return_to, ~p"/backoffice/contract-types?#{clean_params}")
  end

  defp assign_columns_and_actions(socket) do
    columns = [
      %{header: gettext("Code"), component: &text_cell/1, key: :code, field: "code"},
      %{header: gettext("Name"), component: &text_cell/1, key: :name, field: "name"},
      %{
        header: gettext("Description"),
        component: &text_cell/1,
        key: :description,
        field: "description"
      }
    ]

    actions = [
      %{
        component: fn assigns ->
          encrypted_id = LiveViewHelpers.encrypt_id(assigns.row.id)

          edit_path =
            ~p"/backoffice/contract-types?#{Map.merge(socket.assigns.query_params, %{action: "edit", id: encrypted_id})}"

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
          encrypted_id = LiveViewHelpers.encrypt_id(assigns.row.id)

          assigns = assign(assigns, :encrypted_id, encrypted_id)

          ~H"""
          <button
            phx-click="delete"
            phx-value-id={@encrypted_id}
            data-confirm={gettext("Are you sure you want to delete this contract type?")}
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
      %{label: gettext("Code"), field: :code, placeholder: gettext("Filter by code...")},
      %{label: gettext("Name"), field: :name, placeholder: gettext("Filter by name...")}
    ]

    assign(socket,
      columns: columns,
      actions: actions,
      filters: filters
    )
  end

  defp text_cell(assigns), do: ~H"<span>{Map.get(@row, @key)}</span>"
end
