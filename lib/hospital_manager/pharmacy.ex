defmodule HospitalManager.Pharmacy do
  @moduledoc """
  The Pharmacy context, for managing inventory items.
  """
  import Ecto.Query, warn: false
  import HospitalManager.Utils.AuditQueryHelpers
  alias HospitalManager.Repo

  alias HospitalManager.Nomenclatures.Drug
  alias HospitalManager.Pharmacy.InventoryItem

  @sortable_fields [
    :drug_code,
    :drug_name,
    :type,
    :quantity,
    :unit_price,
    :drug_concentration,
    :unit_of_measure,
    :lot_number,
    :store,
    :expiration_date,
    :inserted_by,
    :updated_by
  ]

  @doc """
  Returns a paginated list of pharmacy inventory items.
  """
  def list_inventory_items(params \\ %{}) do
    page_num = parse_page_param(params["page"], 1)
    page_size = parse_page_param(params["page_size"], 15)

    base_query = from(i in InventoryItem, preload: [:inserted_by, :updated_by])

    filtered_query = apply_filters(base_query, params)
    ordered_query = apply_sorting(filtered_query, params)

    Repo.paginate(ordered_query, page: page_num, page_size: page_size)
  end

  @doc """
  Gets a single inventory item.
  """
  def get_inventory_item(id) do
    Repo.get(InventoryItem, id)
    |> case do
      nil -> nil
      item -> Repo.preload(item, [:inserted_by, :updated_by])
    end
  end

  @doc """
  Creates a new inventory item.
  """
  def create_inventory_item(attrs \\ %{}, current_user \\ nil) do
    %InventoryItem{}
    |> InventoryItem.changeset(attrs, current_user)
    |> Repo.insert()
  end

  @doc """
  Updates an inventory item.
  """
  def update_inventory_item(%InventoryItem{} = item, attrs, current_user \\ nil) do
    item
    |> InventoryItem.changeset(attrs, current_user)
    |> Repo.update()
  end

  @doc """
  Returns a `Changeset` for an inventory item.
  """
  def change_inventory_item(%InventoryItem{} = item, attrs \\ %{}, current_user \\ nil) do
    InventoryItem.changeset(item, attrs, current_user)
  end

  # --- Private Helpers ---

  defp apply_filters(query, params) do
    Enum.reduce(params, query, fn {key, value}, acc_query ->
      key_str = to_string(key)

      if key_str not in ["page", "page_size", "sort_by", "sort_direction"] && value != "" &&
           !is_nil(value) do
        apply_single_filter(acc_query, key_str, value)
      else
        acc_query
      end
    end)
  end

  defp apply_single_filter(query, "search_drug_code", value) do
    from q in query, where: ilike(q.drug_code, ^"%#{value}%")
  end

  defp apply_single_filter(query, "search_drug_name", value) do
    from q in query, where: ilike(q.drug_name, ^"%#{value}%")
  end

  defp apply_single_filter(query, "search_drug_concentration", value) do
    from q in query, where: ilike(q.drug_concentration, ^"%#{value}%")
  end

  defp apply_single_filter(query, "search_lot", value) do
    from q in query, where: ilike(q.lot_number, ^"%#{value}%")
  end

  defp apply_single_filter(query, "search_store", value) do
    from q in query, where: ilike(q.store, ^"%#{value}%")
  end

  defp apply_single_filter(query, "search_inserted_by", value) do
    filter_by_pharmacy_audit_user(query, value, :inserted_by)
  end

  defp apply_single_filter(query, "search_updated_by", value) do
    filter_by_pharmacy_audit_user(query, value, :updated_by)
  end

  defp apply_single_filter(query, _other_key, _value), do: query

  defp filter_by_pharmacy_audit_user(query, term, _assoc_name) when term in [nil, ""], do: query

  defp filter_by_pharmacy_audit_user(query, term, assoc_name) do
    alias_name = get_user_alias(assoc_name)

    query
    |> maybe_join_pharmacy_audit_user(assoc_name)
    |> where(
      [i, {^alias_name, u}],
      ilike(
        fragment("CONCAT(COALESCE(?, ''), ' ', COALESCE(?, ''))", u.first_name, u.last_name),
        ^"%#{term}%"
      ) or
        ilike(u.email, ^"%#{term}%")
    )
  end

  defp maybe_join_pharmacy_audit_user(query, assoc_name) do
    alias_name = get_user_alias(assoc_name)

    if has_named_binding?(query, alias_name) do
      query
    else
      join(query, :left, [i], u in assoc(i, ^assoc_name), as: ^alias_name)
    end
  end

  defp apply_sorting(query, params) do
    sort_by_param = params["sort_by"]
    sort_direction_param = params["sort_direction"]

    sort_direction =
      if sort_direction_param == "desc" or sort_direction_param == :desc, do: :desc, else: :asc

    sort_by_atom = Enum.find(@sortable_fields, fn field -> to_string(field) == sort_by_param end)
    validated_sort_by = sort_by_atom || :drug_name

    case validated_sort_by do
      :inserted_by ->
        query
        |> maybe_join_pharmacy_audit_user(:inserted_by)
        |> order_by(
          [i, inserted_by_user: u],
          [
            {^sort_direction,
             fragment("CONCAT(COALESCE(?, ''), ' ', COALESCE(?, ''))", u.first_name, u.last_name)}
          ]
        )

      :updated_by ->
        query
        |> maybe_join_pharmacy_audit_user(:updated_by)
        |> order_by(
          [i, updated_by_user: u],
          [
            {^sort_direction,
             fragment("CONCAT(COALESCE(?, ''), ' ', COALESCE(?, ''))", u.first_name, u.last_name)}
          ]
        )

      _ ->
        from(q in query, order_by: [{^sort_direction, field(q, ^validated_sort_by)}])
    end
  end

  defp parse_page_param(raw_param, _default_value) when is_integer(raw_param) and raw_param > 0 do
    raw_param
  end

  defp parse_page_param(raw_param, default_value) when is_binary(raw_param) do
    case Integer.parse(raw_param) do
      {val, ""} when val > 0 -> val
      _ -> default_value
    end
  end

  defp parse_page_param(_raw_param, default_value) do
    default_value
  end

  @doc """
  Searches for drugs by name or code, for selection popups.
  """
  def search_drugs_for_selection(query, limit \\ 20) do
    pattern = "%#{query}%"

    base_query =
      from d in Drug,
        select: %{
          id: d.id,
          code: d.code,
          name: d.name,
          concentration: d.concentration,
          price_per_package: d.price_per_package,
          qty_per_package: d.qty_per_package,
          pharmaceutical_form: d.pharmaceutical_form
        }

    filtered_query =
      if query != "" do
        from d in base_query,
          where: ilike(d.name, ^pattern) or ilike(d.code, ^pattern)
      else
        base_query
      end

    query_ordered =
      from d in subquery(filtered_query),
        order_by: d.name,
        limit: ^limit

    Repo.all(query_ordered)
  end
end
