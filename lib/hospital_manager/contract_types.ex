defmodule HospitalManager.ContractTypes do
  @moduledoc """
  The context for managing ContractTypes.
  """
  import Ecto.Query, warn: false
  import HospitalManager.Utils.AuditQueryHelpers

  alias HospitalManager.Contracts.ContractType
  alias HospitalManager.Repo
  alias HospitalManager.Utils.QueryHelpers

  @allowed_sort_fields [:code, :name, :description, :inserted_by, :updated_by]

  @doc """
  Returns a paginated list of non-deleted contract types.
  """
  def list_contract_types(params \\ %{}, opts \\ []) do
    preloads = Keyword.get(opts, :preloads, [])
    sort_by = QueryHelpers.get_sort_by(params["sort_by"], @allowed_sort_fields, :name)
    sort_direction = QueryHelpers.get_sort_direction(params["sort_direction"])

    from(ct in ContractType, where: ct.is_deleted == false, preload: ^preloads)
    |> maybe_apply_filters(params)
    |> apply_sorting(sort_by, sort_direction)
    |> Repo.paginate(params)
  end

  defp maybe_apply_filters(query, params) do
    query
    |> maybe_filter_by_term(params["search_term"])
    |> QueryHelpers.maybe_filter(:code, params["code"])
    |> QueryHelpers.maybe_filter(:name, params["name"])
    |> filter_by_contract_types_audit_user(params["search_inserted_by"], :inserted_by)
    |> filter_by_contract_types_audit_user(params["search_updated_by"], :updated_by)
  end

  defp maybe_filter_by_term(query, term) when term in [nil, ""], do: query

  defp maybe_filter_by_term(query, term) do
    term = "%#{term}%"
    where(query, [ct], ilike(ct.name, ^term) or ilike(ct.code, ^term))
  end

  defp filter_by_contract_types_audit_user(query, term, _assoc_name) when term in [nil, ""],
    do: query

  defp filter_by_contract_types_audit_user(query, term, assoc_name) do
    alias_name = get_user_alias(assoc_name)

    query
    |> maybe_join_contract_types_audit_user(assoc_name)
    |> where(
      [ct, {^alias_name, u}],
      ilike(
        fragment("CONCAT(COALESCE(?, ''), ' ', COALESCE(?, ''))", u.first_name, u.last_name),
        ^"%#{term}%"
      ) or
        ilike(u.email, ^"%#{term}%")
    )
  end

  defp maybe_join_contract_types_audit_user(query, assoc_name) do
    alias_name = get_user_alias(assoc_name)

    if has_named_binding?(query, alias_name) do
      query
    else
      join(query, :left, [ct], u in assoc(ct, ^assoc_name), as: ^alias_name)
    end
  end

  defp apply_sorting(query, sort_by, sort_direction) do
    case sort_by do
      :inserted_by ->
        query
        |> maybe_join_contract_types_audit_user(:inserted_by)
        |> order_by(
          [ct, inserted_by_user: u],
          [
            {^sort_direction,
             fragment("CONCAT(COALESCE(?, ''), ' ', COALESCE(?, ''))", u.first_name, u.last_name)}
          ]
        )

      :updated_by ->
        query
        |> maybe_join_contract_types_audit_user(:updated_by)
        |> order_by(
          [ct, updated_by_user: u],
          [
            {^sort_direction,
             fragment("CONCAT(COALESCE(?, ''), ' ', COALESCE(?, ''))", u.first_name, u.last_name)}
          ]
        )

      field when field in [:name, :code, :description, :inserted_at, :updated_at] ->
        order_by(query, [ct], [{^sort_direction, field(ct, ^field)}])

      _ ->
        order_by(query, [ct], [{:asc, :name}])
    end
  end

  def get_contract_type!(id), do: Repo.get!(ContractType, id)

  @doc "Creates a contract type and sets audit fields."
  def create_contract_type(attrs, current_user) do
    %ContractType{}
    |> ContractType.changeset(attrs, current_user)
    |> Repo.insert()
  end

  @doc "Updates a contract type and sets the updater."
  def update_contract_type(%ContractType{} = contract_type, attrs, current_user) do
    contract_type
    |> ContractType.changeset(attrs, current_user)
    |> Repo.update()
  end

  @doc "Soft-deletes a contract type."
  def delete_contract_type(%ContractType{} = contract_type, current_user) do
    contract_type
    |> ContractType.changeset(%{is_deleted: true}, current_user)
    |> Repo.update()
  end

  def change_contract_type(%ContractType{} = contract_type, attrs \\ %{}, current_user) do
    ContractType.changeset(contract_type, attrs, current_user)
  end
end
