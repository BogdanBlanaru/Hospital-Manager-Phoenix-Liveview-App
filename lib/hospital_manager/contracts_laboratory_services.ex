defmodule HospitalManager.ContractsLaboratoryServices do
  @moduledoc """
  The context for managing the assignment of laboratory services to contracts.
  """
  import Ecto.Query, warn: false
  import HospitalManager.Utils.AuditQueryHelpers

  alias HospitalManager.Contracts.ContractLaboratoryService
  alias HospitalManager.Repo
  alias HospitalManager.Utils.QueryHelpers

  def list_contract_laboratory_services(params \\ %{}) do
    page_num = QueryHelpers.get_page_number(params["page"])

    page_size =
      if params["page_size"], do: QueryHelpers.get_page_number(params["page_size"]), else: 15

    allowed_sort_fields = [
      :laboratory_service_name,
      :contract_number,
      :price,
      :inserted_by,
      :updated_by
    ]

    sort_by =
      QueryHelpers.get_sort_by(params["sort_by"], allowed_sort_fields, :laboratory_service_name)

    sort_direction = QueryHelpers.get_sort_direction(params["sort_direction"])

    base_query =
      from(cls in ContractLaboratoryService,
        join: ls in assoc(cls, :laboratory_service),
        join: c in assoc(cls, :contract),
        where: cls.is_deleted == false,
        preload: [:laboratory_service, :contract, :inserted_by, :updated_by]
      )

    query =
      base_query
      |> apply_search_filters(params)
      |> apply_contracts_lab_services_sorting(sort_by, sort_direction)

    Repo.paginate(query, page: page_num, page_size: page_size)
  end

  defp apply_search_filters(query, params) do
    query
    |> maybe_apply_filter(params["laboratory_service_name"], fn q, term ->
      from [_, ls, _] in q, where: ilike(ls.name, ^"%#{term}%")
    end)
    |> maybe_apply_filter(params["contract_number"], fn q, term ->
      from [_, _, c] in q, where: ilike(c.number, ^"%#{term}%")
    end)
    |> filter_by_contracts_lab_services_audit_user(params["search_inserted_by"], :inserted_by)
    |> filter_by_contracts_lab_services_audit_user(params["search_updated_by"], :updated_by)
  end

  defp maybe_apply_filter(query, term, _func) when term in [nil, ""], do: query
  defp maybe_apply_filter(query, term, func), do: func.(query, term)

  defp filter_by_contracts_lab_services_audit_user(query, term, _assoc_name)
       when term in [nil, ""],
       do: query

  defp filter_by_contracts_lab_services_audit_user(query, term, assoc_name) do
    alias_name = get_user_alias(assoc_name)

    query
    |> maybe_join_contracts_lab_services_audit_user(assoc_name)
    |> where(
      [cls, ls, c, {^alias_name, u}],
      ilike(
        fragment("CONCAT(COALESCE(?, ''), ' ', COALESCE(?, ''))", u.first_name, u.last_name),
        ^"%#{term}%"
      ) or
        ilike(u.email, ^"%#{term}%")
    )
  end

  defp maybe_join_contracts_lab_services_audit_user(query, assoc_name) do
    alias_name = get_user_alias(assoc_name)

    if has_named_binding?(query, alias_name) do
      query
    else
      join(query, :left, [cls, ls, c], u in assoc(cls, ^assoc_name), as: ^alias_name)
    end
  end

  defp apply_contracts_lab_services_sorting(query, sort_field, sort_direction) do
    case sort_field do
      :laboratory_service_name ->
        from([_cls, ls, _c] in query, order_by: [{^sort_direction, ls.name}])

      :contract_number ->
        from([_cls, _ls, c] in query, order_by: [{^sort_direction, c.number}])

      :price ->
        from([cls, _ls, _c] in query, order_by: [{^sort_direction, cls.price}])

      :inserted_by ->
        query
        |> maybe_join_contracts_lab_services_audit_user(:inserted_by)
        |> order_by(
          [cls, ls, c, inserted_by_user: u],
          [
            {^sort_direction,
             fragment("CONCAT(COALESCE(?, ''), ' ', COALESCE(?, ''))", u.first_name, u.last_name)}
          ]
        )

      :updated_by ->
        query
        |> maybe_join_contracts_lab_services_audit_user(:updated_by)
        |> order_by(
          [cls, ls, c, updated_by_user: u],
          [
            {^sort_direction,
             fragment("CONCAT(COALESCE(?, ''), ' ', COALESCE(?, ''))", u.first_name, u.last_name)}
          ]
        )

      _ ->
        from([cls, _ls, _c] in query, order_by: [{^sort_direction, cls.inserted_at}])
    end
  end

  @doc "Gets a single contract laboratory service by ID."
  def get_contract_laboratory_service!(id) do
    Repo.get!(ContractLaboratoryService, id)
    |> Repo.preload([:laboratory_service, :contract, :inserted_by, :updated_by])
  end

  @doc "Creates a contract laboratory service assignment."
  def create_contract_laboratory_service(attrs, current_user \\ nil) do
    %ContractLaboratoryService{}
    |> ContractLaboratoryService.changeset(attrs, current_user)
    |> Repo.insert()
  end

  @doc "Updates a contract laboratory service assignment."
  def update_contract_laboratory_service(
        %ContractLaboratoryService{} = assignment,
        attrs,
        current_user \\ nil
      ) do
    assignment
    |> ContractLaboratoryService.changeset(attrs, current_user)
    |> Repo.update()
  end

  @doc "Soft deletes a contract laboratory service assignment."
  def soft_delete_contract_laboratory_service(
        %ContractLaboratoryService{} = assignment,
        current_user \\ nil
      ) do
    assignment
    |> ContractLaboratoryService.changeset(%{"is_deleted" => true}, current_user)
    |> Repo.update()
  end

  @doc "Returns a changeset for tracking assignment changes."
  def change_contract_laboratory_service(%ContractLaboratoryService{} = assignment, attrs \\ %{}) do
    ContractLaboratoryService.changeset(assignment, attrs)
  end
end
