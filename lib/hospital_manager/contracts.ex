defmodule HospitalManager.Contracts do
  @moduledoc """
  The context for managing Contracts.
  """
  import Ecto.Query, warn: false
  import HospitalManager.Utils.AuditQueryHelpers

  alias HospitalManager.Contracts.Contract
  alias HospitalManager.Contracts.ContractType
  alias HospitalManager.Contracts.Supplier
  alias HospitalManager.Repo
  alias HospitalManager.Utils.QueryHelpers

  @allowed_sort_fields [
    :number,
    :start_date,
    :end_date,
    :is_default,
    :supplier_name,
    :contract_type_name,
    :inserted_by,
    :updated_by
  ]

  @doc """
  Returns a paginated list of non-deleted contracts.
  """
  def list_contracts(params \\ %{}) do
    from(c in Contract,
      join: s in Supplier,
      on: c.supplier_id == s.id,
      join: ct in ContractType,
      on: c.contract_type_id == ct.id,
      where:
        c.is_deleted == false and
          s.is_deleted == false and
          ct.is_deleted == false,
      preload: [supplier: s, contract_type: ct, inserted_by: [], updated_by: []]
    )
    |> apply_query_options(params)
    |> Repo.paginate(params)
  end

  @doc "Gets a single contract by its ID, with preloaded associations."
  def get_contract!(id) do
    Repo.get!(Contract, id)
    |> Repo.preload([:contract_type, :supplier])
  end

  @doc "Creates a contract."
  def create_contract(attrs, current_user) do
    %Contract{}
    |> Contract.changeset(attrs, current_user)
    |> Repo.insert()
  end

  @doc "Updates a contract."
  def update_contract(%Contract{} = contract, attrs, current_user) do
    contract
    |> Contract.changeset(attrs, current_user)
    |> Repo.update()
  end

  @doc "Soft-deletes a contract."
  def delete_contract(%Contract{} = contract, current_user) do
    contract
    |> Contract.changeset(%{is_deleted: true}, current_user)
    |> Repo.update()
  end

  @doc "Creates a changeset for a contract, used by the form component."
  def change_contract(%Contract{} = contract, attrs, current_user) do
    Contract.changeset(contract, attrs, current_user)
  end

  defp apply_query_options(query, params) do
    sort_by = QueryHelpers.get_sort_by(params["sort_by"], @allowed_sort_fields, :number)
    sort_dir = QueryHelpers.get_sort_direction(params["sort_direction"])

    query
    |> QueryHelpers.maybe_filter(:number, params["number"])
    |> maybe_filter_join(:supplier_name, params["supplier_name"])
    |> maybe_filter_join(:contract_type_name, params["contract_type_name"])
    |> filter_by_contracts_audit_user(params["search_inserted_by"], :inserted_by)
    |> filter_by_contracts_audit_user(params["search_updated_by"], :updated_by)
    |> apply_contracts_sorting(sort_by, sort_dir)
  end

  defp filter_by_contracts_audit_user(query, term, _assoc_name) when term in [nil, ""], do: query

  defp filter_by_contracts_audit_user(query, term, assoc_name) do
    alias_name = get_user_alias(assoc_name)

    query
    |> maybe_join_contracts_audit_user(assoc_name)
    |> where(
      [c, s, ct, {^alias_name, u}],
      ilike(
        fragment("CONCAT(COALESCE(?, ''), ' ', COALESCE(?, ''))", u.first_name, u.last_name),
        ^"%#{term}%"
      ) or
        ilike(u.email, ^"%#{term}%")
    )
  end

  defp maybe_join_contracts_audit_user(query, assoc_name) do
    alias_name = get_user_alias(assoc_name)

    if has_named_binding?(query, alias_name) do
      query
    else
      join(query, :left, [c, s, ct], u in assoc(c, ^assoc_name), as: ^alias_name)
    end
  end

  defp maybe_filter_join(query, _field, value) when value in [nil, ""], do: query

  defp maybe_filter_join(query, :supplier_name, value),
    do: where(query, [_, s, _], ilike(s.name, ^"%#{value}%"))

  defp maybe_filter_join(query, :contract_type_name, value),
    do: where(query, [_, _, ct], ilike(ct.name, ^"%#{value}%"))

  defp apply_contracts_sorting(query, sort_by, sort_dir) do
    case sort_by do
      :supplier_name ->
        order_by(query, [c, s, ct], [{^sort_dir, s.name}])

      :contract_type_name ->
        order_by(query, [c, s, ct], [{^sort_dir, ct.name}])

      :inserted_by ->
        query
        |> maybe_join_contracts_audit_user(:inserted_by)
        |> order_by(
          [c, s, ct, inserted_by_user: u],
          [
            {^sort_dir,
             fragment("CONCAT(COALESCE(?, ''), ' ', COALESCE(?, ''))", u.first_name, u.last_name)}
          ]
        )

      :updated_by ->
        query
        |> maybe_join_contracts_audit_user(:updated_by)
        |> order_by(
          [c, s, ct, updated_by_user: u],
          [
            {^sort_dir,
             fragment("CONCAT(COALESCE(?, ''), ' ', COALESCE(?, ''))", u.first_name, u.last_name)}
          ]
        )

      field when field in [:number, :start_date, :end_date, :is_default] ->
        order_by(query, [c, s, ct], [{^sort_dir, field(c, ^field)}])

      _ ->
        order_by(query, [c, s, ct], [{^sort_dir, :number}])
    end
  end
end
