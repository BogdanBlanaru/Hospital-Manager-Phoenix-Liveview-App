defmodule HospitalManager.LaboratoryServicesNomenclature do
  @moduledoc "The context for managing Laboratory Services, including CRUD and import operations."
  import Ecto.Query, warn: false
  import HospitalManager.Utils.AuditQueryHelpers
  alias HospitalManager.Nomenclatures.LaboratoryService
  alias HospitalManager.Repo
  require Logger

  @batch_size 500
  @sortable_fields [
    :code,
    :name,
    :service_type,
    :valid_from,
    :valid_to,
    :inserted_by,
    :updated_by
  ]

  def list_laboratory_services(params \\ %{}) do
    sort_by_param = Map.get(params, "sort_by", "name")

    sort_by =
      if String.to_atom(sort_by_param) in @sortable_fields,
        do: String.to_atom(sort_by_param),
        else: :name

    sort_direction = Map.get(params, "sort_direction", "asc") |> String.to_atom()

    base_query = from(s in LaboratoryService, preload: [:inserted_by, :updated_by])

    filtered_query =
      base_query
      |> apply_code_filter(params)
      |> apply_name_filter(params)
      |> apply_audit_filters(params)

    ordered_query = apply_sorting(filtered_query, sort_by, sort_direction)

    Repo.paginate(ordered_query, params)
  end

  defp apply_sorting(query, sort_by, sort_direction) do
    case sort_by do
      :inserted_by ->
        query
        |> maybe_join_lab_services_audit_user(:inserted_by)
        |> order_by(
          [s, inserted_by_user: u],
          [
            {^sort_direction,
             fragment("CONCAT(COALESCE(?, ''), ' ', COALESCE(?, ''))", u.first_name, u.last_name)}
          ]
        )

      :updated_by ->
        query
        |> maybe_join_lab_services_audit_user(:updated_by)
        |> order_by(
          [s, updated_by_user: u],
          [
            {^sort_direction,
             fragment("CONCAT(COALESCE(?, ''), ' ', COALESCE(?, ''))", u.first_name, u.last_name)}
          ]
        )

      _ ->
        order_by(query, [{^sort_direction, ^sort_by}])
    end
  end

  defp maybe_join_lab_services_audit_user(query, assoc_name) do
    alias_name = get_user_alias(assoc_name)

    if has_named_binding?(query, alias_name) do
      query
    else
      join(query, :left, [s], u in assoc(s, ^assoc_name), as: ^alias_name)
    end
  end

  defp apply_code_filter(query, %{"code" => code}) when code != "" do
    where(query, [s], ilike(s.code, ^"%#{code}%"))
  end

  defp apply_code_filter(query, _params), do: query

  defp apply_name_filter(query, %{"name" => name}) when name != "" do
    where(query, [s], ilike(s.name, ^"%#{name}%"))
  end

  defp apply_name_filter(query, _params), do: query

  defp apply_audit_filters(query, params) do
    query
    |> filter_by_lab_services_audit_user(params["search_inserted_by"], :inserted_by)
    |> filter_by_lab_services_audit_user(params["search_updated_by"], :updated_by)
  end

  defp filter_by_lab_services_audit_user(query, term, _assoc_name) when term in [nil, ""],
    do: query

  defp filter_by_lab_services_audit_user(query, term, assoc_name) do
    alias_name = get_user_alias(assoc_name)

    query
    |> maybe_join_lab_services_audit_user(assoc_name)
    |> where(
      [s, {^alias_name, u}],
      ilike(
        fragment("CONCAT(COALESCE(?, ''), ' ', COALESCE(?, ''))", u.first_name, u.last_name),
        ^"%#{term}%"
      ) or
        ilike(u.email, ^"%#{term}%")
    )
  end

  def get_laboratory_service!(id),
    do: Repo.get!(LaboratoryService, id) |> Repo.preload([:inserted_by, :updated_by])

  @doc """
  Creates a laboratory service.
  """
  def create_service(attrs, current_user) do
    %LaboratoryService{}
    |> LaboratoryService.changeset(attrs, current_user)
    |> Repo.insert()
  end

  @doc """
  Updates a laboratory service.
  """
  def update_service(%LaboratoryService{} = service, attrs, current_user) do
    service
    |> LaboratoryService.changeset(attrs, current_user)
    |> Repo.update()
  end

  def upsert_services(list) do
    deduplicated_list =
      list
      |> Enum.reverse()
      |> Enum.uniq_by(fn m -> Map.get(m, :code) end)
      |> Enum.reverse()

    duplicates_found = length(list) - length(deduplicated_list)

    if duplicates_found > 0 do
      Logger.info("Removed #{duplicates_found} duplicate entries based on the 'code' field.")
    end

    Logger.info(
      "Upserting #{length(deduplicated_list)} unique services in batches of #{@batch_size}..."
    )

    initial_acc = %{successful_inserts: 0, errors: []}

    result_acc =
      deduplicated_list
      |> Enum.chunk_every(@batch_size)
      |> Enum.with_index(1)
      |> Enum.reduce(initial_acc, &process_laboratory_batch/2)

    log_upsert_completion(result_acc, length(deduplicated_list))

    {:ok, result_acc.successful_inserts, result_acc.errors}
  end

  defp process_laboratory_batch({batch, batch_number}, acc) do
    Logger.info("Processing batch ##{batch_number} with #{Enum.count(batch)} services.")

    now = DateTime.utc_now() |> DateTime.truncate(:second)

    entries =
      Enum.map(batch, fn m ->
        m
        |> Map.put(:inserted_at, now)
        |> Map.put(:updated_at, now)
      end)

    case Repo.transaction(fn ->
           Repo.insert_all(LaboratoryService, entries,
             on_conflict: :replace_all,
             conflict_target: :code,
             returning: false
           )
         end) do
      {:ok, {count, _}} when is_integer(count) ->
        Logger.info("Batch ##{batch_number}: Inserted/updated #{count} records.")
        %{acc | successful_inserts: acc.successful_inserts + count}

      {:ok, {_count, failed_details}} ->
        new_errors = acc.errors ++ [{batch_number, "Partial failure: #{inspect(failed_details)}"}]
        %{acc | errors: new_errors}

      {:error, reason} ->
        new_errors = acc.errors ++ [{batch_number, reason}]
        %{acc | errors: new_errors}
    end
  end

  defp log_upsert_completion(%{successful_inserts: count, errors: []}, total) do
    Logger.info("All batches processed. Total successfully inserted: #{count} / #{total}.")
  end

  defp log_upsert_completion(%{successful_inserts: count, errors: errors}, total) do
    Logger.warning(
      "Some batches failed during laboratory service import. " <>
        "Total successfully inserted: #{count} / #{total}. Errors: #{inspect(errors)}"
    )
  end
end
