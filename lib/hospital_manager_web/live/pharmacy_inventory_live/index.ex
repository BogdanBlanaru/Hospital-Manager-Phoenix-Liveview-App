defmodule HospitalManagerWeb.Live.PharmacyInventoryLive.Index do
  use HospitalManagerWeb, :live_view
  require Logger

  alias HospitalManager.DrugsNomenclature
  alias HospitalManager.Pharmacy
  alias HospitalManager.Pharmacy.InventoryItem
  alias HospitalManager.Utils.BreadcrumbHelper
  alias HospitalManager.Utils.LiveViewHelpers
  alias HospitalManager.Utils.SelectOptions
  alias HospitalManagerWeb.Live.Components.ModalFormComponent
  alias Phoenix.HTML.FormData
  import Ecto.Changeset, only: [get_field: 2]

  @default_page_size 15
  @drug_search_page_size 100

  @impl true
  def mount(params, session, socket) do
    socket =
      socket
      |> BreadcrumbHelper.assign_breadcrumbs(__MODULE__, :index, params)
      |> assign_new_session_values(session)
      |> assign(
        page_title: gettext("Pharmacy Inventory"),
        live_action: :index,
        inventory_item: nil,
        changeset: nil,
        show_modal: false,
        modal_title: nil,
        drug_search_results: [],
        show_row_number: true,
        store_options: SelectOptions.translated_store_options(),
        uom_options: SelectOptions.translated_uom_options(),
        type_options: SelectOptions.translated_type_options(),
        current_path: ~p"/backoffice/pharmacy/inventory",
        show_selection_popup: false,
        selected_drugs: [],
        drug_search_query: "",
        drug_search_results: []
      )

    {:ok, socket, temporary_assigns: [inventory_items: [], page: nil]}
  end

  @impl true
  def handle_params(params, url, socket) do
    socket =
      BreadcrumbHelper.assign_breadcrumbs(
        socket,
        __MODULE__,
        socket.assigns.live_action,
        params
      )

    {sort_by, sort_direction} = get_sort_params(params)
    page = get_page_param(params)
    search_params = extract_search_params_from_url(params)

    query_params_for_pagination =
      Map.merge(search_params, %{
        "sort_by" => sort_by,
        "sort_direction" => Atom.to_string(sort_direction)
      })

    socket =
      socket
      |> assign(sort_by: sort_by, sort_direction: sort_direction)
      |> assign(current_path: URI.parse(url).path)
      |> assign_search_form(search_params)
      |> assign_inventory_items(search_params, page)
      |> assign_patch_return_to(params)
      |> assign_columns_and_actions()
      |> assign(query_params: query_params_for_pagination)
      |> set_modal_state_from_params(params)

    {:noreply, socket}
  end

  @impl true
  def handle_event("show_add_modal", _, socket) do
    socket =
      socket
      |> assign(
        live_action: :new,
        modal_title: gettext("Add Item to Inventory"),
        show_modal: true,
        inventory_item: %InventoryItem{},
        changeset:
          Pharmacy.change_inventory_item(%InventoryItem{}, %{}, socket.assigns.current_user),
        drug_search_results: []
      )

    {:noreply, socket}
  end

  def handle_event("show_manual_add_modal", _, socket) do
    socket =
      socket
      |> assign(
        live_action: :new_manual,
        modal_title: gettext("Add Item Manually"),
        show_modal: true,
        inventory_item: %InventoryItem{},
        changeset:
          Pharmacy.change_inventory_item(
            %InventoryItem{},
            %{"type" => "drug"},
            socket.assigns.current_user
          )
      )

    {:noreply, socket}
  end

  def handle_event("show_multiple_add_modal", _params, socket) do
    socket =
      socket
      |> assign(
        live_action: :multiple_add,
        modal_title: gettext("Add Multiple Drugs"),
        show_selection_popup: true,
        selected_drugs: [],
        drug_search_query: "",
        drug_search_results: []
      )

    {:noreply, socket}
  end

  def handle_event("hide_modal", _, socket) do
    if socket.assigns.live_action == :edit do
      {:noreply, push_patch(socket, to: socket.assigns.patch_return_to)}
    else
      {:noreply, hide_and_reset_modal(socket)}
    end
  end

  @impl true
  def handle_event("search_drug", %{"query" => query}, socket) do
    results =
      if String.trim(query) == "" do
        []
      else
        search_params = %{
          "search_term" => query,
          "page_size" => @drug_search_page_size,
          "sort_by" => "name",
          "sort_direction" => :asc
        }

        DrugsNomenclature.list_drugs(search_params).entries
      end

    {:noreply, assign(socket, drug_search_results: results)}
  end

  @impl true
  def handle_event("select_drug", %{"id" => drug_id}, socket) do
    drug = DrugsNomenclature.get_drug(drug_id)

    attrs = %{
      "drug_code" => drug.code,
      "drug_name" => drug.name,
      "drug_concentration" => drug.concentration,
      "unit_price" => drug.price_per_package,
      "unit_of_measure" => "BUC",
      "type" => "drug"
    }

    changeset =
      Pharmacy.change_inventory_item(
        socket.assigns.inventory_item,
        attrs,
        socket.assigns.current_user
      )

    socket =
      socket
      |> assign(changeset: changeset, drug_search_results: [])

    {:noreply, socket}
  end

  @impl true
  def handle_event("search", %{"search" => search_params}, socket) do
    do_search(socket, search_params)
  end

  @impl true
  def handle_event("search", search_params, socket) when is_map(search_params) do
    do_search(socket, search_params)
  end

  @impl true
  def handle_event("clear_search", _value, socket) do
    {:noreply, push_patch(socket, to: ~p"/backoffice/pharmacy/inventory")}
  end

  @impl true
  def handle_event("close_popup", _params, socket) do
    {:noreply, assign(socket, show_selection_popup: false)}
  end

  @impl true
  def handle_event("sort", %{"field" => field_str}, socket) do
    current_sort_by = socket.assigns.sort_by
    current_sort_dir = socket.assigns.sort_direction

    new_sort_dir =
      if current_sort_by == field_str do
        if current_sort_dir == :asc, do: :desc, else: :asc
      else
        :asc
      end

    search_form = socket.assigns.search_form
    current_search_params = if search_form, do: search_form.params, else: %{}

    all_params =
      current_search_params
      |> Map.merge(%{
        "sort_by" => field_str,
        "sort_direction" => Atom.to_string(new_sort_dir)
      })
      |> Map.drop(["page"])

    {:noreply, push_patch(socket, to: ~p"/backoffice/pharmacy/inventory?#{all_params}")}
  end

  @impl true
  def handle_info(
        {HospitalManagerWeb.Live.Components.SelectionPopUp, {:items_selected, selected_drugs}},
        socket
      ) do
    successful_inserts =
      Enum.reduce(selected_drugs, 0, fn drug, acc ->
        attrs = %{
          drug_code: drug.code,
          drug_name: drug.name,
          drug_concentration: "",
          quantity: 0,
          unit_price: Map.get(drug, :price_per_package, Decimal.new("0.0")),
          lot_number: "",
          store: "-",
          unit_of_measure: "-",
          expiration_date: Date.utc_today() |> Date.add(1),
          type: "-"
        }

        case Pharmacy.create_inventory_item(attrs, socket.assigns.current_user) do
          {:ok, _item} ->
            acc + 1

          {:error, changeset} ->
            Logger.error("Failed to insert item: #{inspect(changeset)}")
            acc
        end
      end)

    page = get_page_param(socket.assigns)
    search_form = socket.assigns.search_form
    search_params = if search_form, do: search_form.params, else: %{}

    context_params =
      Map.merge(search_params, %{
        "page" => page,
        "page_size" => @default_page_size,
        "sort_by" => socket.assigns.sort_by,
        "sort_direction" => Atom.to_string(socket.assigns.sort_direction)
      })

    paginated_result = Pharmacy.list_inventory_items(context_params)

    flash_message =
      if successful_inserts > 0 do
        gettext("Successfully added %{count} drug(s).", count: successful_inserts)
      end

    {:noreply,
     socket
     |> assign(show_selection_popup: false)
     |> assign(inventory_items: paginated_result.entries)
     |> assign(page: paginated_result)
     |> put_flash(:info, flash_message)}
  end

  def handle_info({HospitalManagerWeb.Live.Components.SelectionPopUp, :close_popup}, socket) do
    {:noreply, assign(socket, show_selection_popup: false)}
  end

  @impl true
  def handle_info({ModalFormComponent, {:saved, _item}}, socket) do
    socket = put_flash(socket, :info, gettext("Inventory item saved successfully."))
    {:noreply, push_patch(socket, to: socket.assigns.patch_return_to)}
  end

  # --- Helper Functions ---

  defp set_modal_state_from_params(socket, %{"action" => "edit", "id" => encrypted_id}) do
    case LiveViewHelpers.decrypt_id(encrypted_id) do
      {:ok, id} ->
        case Pharmacy.get_inventory_item(id) do
          %InventoryItem{} = item ->
            socket
            |> assign(
              live_action: :edit,
              modal_title: gettext("Edit Inventory Item"),
              show_modal: true,
              inventory_item: item,
              changeset: Pharmacy.change_inventory_item(item, %{}, socket.assigns.current_user)
            )

          nil ->
            socket
            |> put_flash(:error, gettext("Inventory item not found."))
            |> hide_and_reset_modal()
        end

      {:error, :invalid} ->
        socket
        |> put_flash(:error, gettext("Something went wrong. Please try again."))
        |> hide_and_reset_modal()
    end
  end

  defp set_modal_state_from_params(socket, _params) do
    if socket.assigns.show_modal && socket.assigns.live_action not in [:new, :new_manual] do
      hide_and_reset_modal(socket)
    else
      socket
    end
  end

  defp hide_and_reset_modal(socket) do
    assign(socket,
      show_modal: false,
      live_action: :index,
      inventory_item: nil,
      changeset: nil,
      modal_title: nil,
      drug_search_results: []
    )
  end

  defp do_search(socket, search_params) do
    cleaned_params =
      search_params
      |> Enum.filter(fn {k, v} ->
        is_binary(k) and String.starts_with?(k, "search_") and v != ""
      end)
      |> Map.new()

    all_params =
      Map.merge(cleaned_params, %{
        "sort_by" => socket.assigns.sort_by,
        "sort_direction" => Atom.to_string(socket.assigns.sort_direction)
      })

    {:noreply, push_patch(socket, to: ~p"/backoffice/pharmacy/inventory?#{all_params}")}
  end

  defp assign_columns_and_actions(socket) do
    return_path = socket.assigns.patch_return_to

    columns = [
      %{
        header: gettext("Code"),
        component: &__MODULE__.text_cell/1,
        key: :drug_code,
        field: :drug_code
      },
      %{
        header: gettext("Commercial Name"),
        component: &__MODULE__.text_cell/1,
        key: :drug_name,
        field: :drug_name,
        td_class: "px-2 py-1.5 max-w-xs"
      },
      %{
        header: gettext("Type"),
        component: &__MODULE__.type_cell/1,
        key: :type,
        field: :type
      },
      %{
        header: gettext("Quantity"),
        component: &__MODULE__.text_cell/1,
        key: :quantity,
        field: :quantity
      },
      %{
        header: gettext("Unit Price"),
        component: &__MODULE__.decimal_cell/1,
        key: :unit_price,
        field: :unit_price
      },
      %{
        header: gettext("Concentration"),
        component: &__MODULE__.text_cell/1,
        key: :drug_concentration,
        field: :drug_concentration
      },
      %{
        header: gettext("UoM"),
        component: &__MODULE__.text_cell/1,
        key: :unit_of_measure,
        field: :unit_of_measure
      },
      %{
        header: gettext("Lot"),
        component: &__MODULE__.text_cell/1,
        key: :lot_number,
        field: :lot_number
      },
      %{
        header: gettext("Store"),
        component: &__MODULE__.text_cell/1,
        key: :store,
        field: :store
      },
      %{
        header: gettext("Expiration Date"),
        component: &__MODULE__.date_cell/1,
        key: :expiration_date,
        field: :expiration_date
      }
    ]

    actions = [
      %{
        component: fn assigns ->
          encrypted_id = LiveViewHelpers.encrypt_id(assigns.row.id)
          separator = if String.contains?(return_path, "?"), do: "&", else: "?"
          edit_path = "#{return_path}#{separator}action=edit&id=#{encrypted_id}"

          assigns = assign(assigns, :edit_path, edit_path)

          ~H"""
          <.link patch={@edit_path} class="text-blue-600 hover:text-blue-800" title={gettext("Edit")}>
            <.icon name="hero-pencil-solid" class="w-4 h-4" />
          </.link>
          """
        end
      }
    ]

    filters = [
      %{label: gettext("Code"), field: :search_drug_code, placeholder: gettext("Code...")},
      %{
        label: gettext("Commercial Name"),
        field: :search_drug_name,
        placeholder: gettext("Name...")
      },
      %{
        label: gettext("Concentration"),
        field: :search_drug_concentration,
        placeholder: gettext("Concentration...")
      },
      %{label: gettext("Lot"), field: :search_lot, placeholder: gettext("Lot...")},
      %{label: gettext("Store"), field: :search_store, placeholder: gettext("Store...")}
    ]

    assign(socket, columns: columns, actions: actions, filters: filters)
  end

  defp assign_inventory_items(socket, params, page) do
    context_params =
      Map.merge(params, %{
        "page" => page,
        "page_size" => @default_page_size,
        "sort_by" => socket.assigns.sort_by,
        "sort_direction" => socket.assigns.sort_direction
      })

    paginated_result = Pharmacy.list_inventory_items(context_params)
    assign(socket, inventory_items: paginated_result.entries, page: paginated_result)
  end

  defp get_sort_params(params) do
    sort_by = params["sort_by"] || "drug_name"
    sort_direction_str = params["sort_direction"] || "asc"
    sort_direction = if sort_direction_str == "desc", do: :desc, else: :asc
    {sort_by, sort_direction}
  end

  defp get_page_param(params) do
    case Integer.parse(params["page"] || "1") do
      {page, ""} when page > 0 -> page
      _ -> 1
    end
  end

  defp assign_search_form(socket, params) do
    fields_with_types = %{
      search_drug_code: :string,
      search_drug_name: :string,
      search_drug_concentration: :string,
      search_lot: :string,
      search_store: :string,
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

    assign(socket, :search_form, FormData.to_form(changeset, as: :search))
  end

  defp extract_search_params_from_url(params) do
    search_fields = [
      "search_drug_code",
      "search_drug_name",
      "search_drug_concentration",
      "search_lot",
      "search_store",
      "search_inserted_by",
      "search_updated_by"
    ]

    search_fields
    |> Enum.map(fn field -> {field, Map.get(params, field, "")} end)
    |> Map.new()
  end

  defp assign_new_session_values(socket, session) do
    current_user = socket.assigns[:current_user] || get_user_from_token(session)
    assign(socket, :current_user, current_user)
  end

  defp get_user_from_token(session) do
    case session["user_token"] do
      nil ->
        nil

      token ->
        case HospitalManager.Accounts.get_user_by_session_token(token) do
          nil -> nil
          user -> user
        end
    end
  end

  defp assign_patch_return_to(socket, all_url_params) do
    page_param =
      if socket.assigns.page && socket.assigns.page.page_number > 1,
        do: %{"page" => socket.assigns.page.page_number},
        else: %{}

    clean_query_params = Map.drop(all_url_params, ["action", "id"])
    all_params = Map.merge(clean_query_params, page_param)

    all_params =
      if Map.get(all_params, "page") == 1, do: Map.drop(all_params, ["page"]), else: all_params

    patch_return_to = ~p"/backoffice/pharmacy/inventory?#{all_params}"
    assign(socket, :patch_return_to, patch_return_to)
  end

  # --- Cell components ---

  def text_cell(assigns) do
    assigns = Map.put(assigns, :text_value, Map.get(assigns.row, assigns.key))
    ~H"<span>{@text_value}</span>"
  end

  def date_cell(assigns) do
    formatted_date =
      case Map.get(assigns.row, assigns.key) do
        nil ->
          "-"

        date ->
          Calendar.strftime(date, "%d-%m-%Y")
      end

    assigns = Map.put(assigns, :formatted_date, formatted_date)

    ~H"""
    <span>{@formatted_date}</span>
    """
  end

  def decimal_cell(assigns) do
    decimal_value =
      case Map.get(assigns.row, assigns.key) do
        nil -> "-"
        value -> Decimal.to_string(value, :normal)
      end

    assigns = Map.put(assigns, :decimal_value, decimal_value)

    ~H"""
    <span>{@decimal_value}</span>
    """
  end

  def type_cell(assigns) do
    type = assigns.row.type
    assigns = Map.put(assigns, :translated_type, translate_type(type))

    ~H"""
    <span>{@translated_type}</span>
    """
  end

  defp translate_type("drug"), do: gettext("Drug")
  defp translate_type("medical_supplies"), do: gettext("Medical Supplies")
  defp translate_type(other), do: other
end
