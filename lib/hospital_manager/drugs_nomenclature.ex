defmodule HospitalManager.DrugsNomenclature do
  @moduledoc """
  The DrugsNomenclature context.

  This module serves as the main API for managing drug data. It provides
  functions for listing, searching, creating, updating, and batch-upserting
  drug records into the database. XML parsing and data transformation are
  delegated to the `HospitalManager.Parsers.DrugsParser` module.
  """
  alias HospitalManager.Nomenclatures.Drug
  alias HospitalManager.Repo
  import Ecto.Query, warn: false
  import HospitalManager.Utils.AuditQueryHelpers
  require Logger

  @batch_size 500

  @sortable_fields [
    :code,
    :name,
    :active_substance,
    :concentration,
    :pharmaceutical_form,
    :company,
    :atc_code,
    :valid_from,
    :inserted_by,
    :updated_by
  ]

  @doc """
  Upserts a list of drug data maps into the database.

  Each batch is processed in its own transaction. The `last_imported_at`
  timestamp is set to the current UTC time for all records in the batch.
  The upsert is based on the unique `code` field.

  Returns `{:ok, successful_inserts_count, list_of_errors}`.
  """
  def upsert_drugs([]) do
    Logger.info("DrugsNomenclature.upsert_drugs: Received empty list, nothing to upsert.")
    {:ok, 0, []}
  end

  def upsert_drugs(drugs_list) do
    total_drugs_to_process = Enum.count(drugs_list)

    Logger.info(
      "DrugsNomenclature.upsert_drugs: Processing #{total_drugs_to_process} drugs in batches of #{@batch_size}."
    )

    initial_acc = %{successful_inserts: 0, errors: []}

    result_acc =
      drugs_list
      |> Enum.chunk_every(@batch_size)
      |> Enum.with_index(1)
      |> Enum.reduce(initial_acc, &process_drug_batch/2)

    log_upsert_completion(result_acc, total_drugs_to_process)
    {:ok, result_acc.successful_inserts, result_acc.errors}
  end

  defp process_drug_batch({batch, batch_number}, acc) do
    Logger.info(
      "DrugsNomenclature.upsert_drugs: Processing batch ##{batch_number} with #{Enum.count(batch)} drugs."
    )

    current_time = DateTime.utc_now() |> DateTime.truncate(:microsecond)

    batch_with_timestamps =
      Enum.map(batch, fn drug_attrs ->
        drug_attrs
        |> Map.put(:last_imported_at, current_time)
        |> Map.put(:inserted_at, current_time)
      end)

    case Repo.transaction(fn ->
           Repo.insert_all(Drug, batch_with_timestamps,
             on_conflict: :replace_all,
             conflict_target: :code,
             returning: false
           )
         end) do
      {:ok, {count, nil_or_empty_list}}
      when is_integer(count) and (is_nil(nil_or_empty_list) or nil_or_empty_list == []) ->
        Logger.info(
          "DrugsNomenclature.upsert_drugs: Successfully upserted batch ##{batch_number} (#{count} drugs)."
        )

        %{acc | successful_inserts: acc.successful_inserts + count}

      {:ok, {_count, failed_details}} ->
        new_errors =
          acc.errors ++ [{batch_number, "Partial failure: #{inspect(failed_details)}"}]

        %{acc | errors: new_errors}

      {:error, reason} ->
        new_errors = acc.errors ++ [{batch_number, reason}]
        %{acc | errors: new_errors}
    end
  end

  defp log_upsert_completion(
         %{successful_inserts: successful_count, errors: []},
         total_drugs_to_process
       ) do
    Logger.info(
      "DrugsNomenclature.upsert_drugs: All batches processed. Total successfully inserted: #{successful_count} / #{total_drugs_to_process}."
    )
  end

  defp log_upsert_completion(
         %{successful_inserts: successful_count, errors: error_list},
         total_drugs_to_process
       ) do
    Logger.warning(
      "DrugsNomenclature.upsert_drugs: Some batches failed. Total successfully inserted: #{successful_count} / #{total_drugs_to_process}. Errors: #{inspect(error_list)}"
    )
  end

  @doc """
  Lists drugs with optional filtering and pagination.
  """
  def list_drugs(params \\ %{}) do
    page_num = parse_page_param(params["page"], 1)
    page_size = parse_page_param(params["page_size"], 15)

    base_query = from(d in Drug, preload: [:inserted_by, :updated_by])
    filtered_query = apply_filters(base_query, params)

    ordered_query = apply_sorting(filtered_query, params)

    Repo.paginate(ordered_query, page: page_num, page_size: page_size)
  end

  defp apply_sorting(query, params) do
    sort_by_param = params["sort_by"]
    sort_direction_param = params["sort_direction"]

    sort_by =
      if is_binary(sort_by_param) do
        String.to_existing_atom(sort_by_param)
      else
        sort_by_param
      end

    sort_direction =
      if is_binary(sort_direction_param) do
        String.to_existing_atom(sort_direction_param)
      else
        sort_direction_param
      end

    validated_sort_by = if sort_by in @sortable_fields, do: sort_by, else: :name
    validated_sort_direction = if sort_direction in [:asc, :desc], do: sort_direction, else: :asc

    case validated_sort_by do
      :inserted_by ->
        query
        |> maybe_join_drugs_audit_user(:inserted_by)
        |> order_by(
          [d, inserted_by_user: u],
          [
            {^validated_sort_direction,
             fragment("CONCAT(COALESCE(?, ''), ' ', COALESCE(?, ''))", u.first_name, u.last_name)}
          ]
        )

      :updated_by ->
        query
        |> maybe_join_drugs_audit_user(:updated_by)
        |> order_by(
          [d, updated_by_user: u],
          [
            {^validated_sort_direction,
             fragment("CONCAT(COALESCE(?, ''), ' ', COALESCE(?, ''))", u.first_name, u.last_name)}
          ]
        )

      _ ->
        from(q in query, order_by: [{^validated_sort_direction, field(q, ^validated_sort_by)}])
    end
  end

  defp parse_page_param(raw_param, default_value) do
    cond do
      is_integer(raw_param) and raw_param > 0 ->
        raw_param

      is_binary(raw_param) ->
        case Integer.parse(raw_param) do
          {val, ""} when val > 0 -> val
          _ -> default_value
        end

      true ->
        default_value
    end
  end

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

  defp apply_single_filter(query, "search_term", value) do
    search_pattern = "%#{value}%"
    from q in query, where: ilike(q.name, ^search_pattern) or ilike(q.code, ^search_pattern)
  end

  defp apply_single_filter(query, "search_code", value) do
    from q in query, where: ilike(q.code, ^"%#{value}%")
  end

  defp apply_single_filter(query, "search_name", value) do
    from q in query, where: ilike(q.name, ^"%#{value}%")
  end

  defp apply_single_filter(query, "search_active_substance", value) do
    from q in query, where: ilike(q.active_substance, ^"%#{value}%")
  end

  defp apply_single_filter(query, "search_atc_code", value) do
    from q in query, where: ilike(q.atc_code, ^"%#{value}%")
  end

  defp apply_single_filter(query, "search_inserted_by", value) do
    filter_by_drugs_audit_user(query, value, :inserted_by)
  end

  defp apply_single_filter(query, "search_updated_by", value) do
    filter_by_drugs_audit_user(query, value, :updated_by)
  end

  defp apply_single_filter(query, _other_key, _value) do
    query
  end

  defp filter_by_drugs_audit_user(query, term, _assoc_name) when term in [nil, ""], do: query

  defp filter_by_drugs_audit_user(query, term, assoc_name) do
    alias_name = get_user_alias(assoc_name)

    query
    |> maybe_join_drugs_audit_user(assoc_name)
    |> where(
      [d, {^alias_name, u}],
      ilike(
        fragment("CONCAT(COALESCE(?, ''), ' ', COALESCE(?, ''))", u.first_name, u.last_name),
        ^"%#{term}%"
      ) or
        ilike(u.email, ^"%#{term}%")
    )
  end

  defp maybe_join_drugs_audit_user(query, assoc_name) do
    alias_name = get_user_alias(assoc_name)

    if has_named_binding?(query, alias_name) do
      query
    else
      join(query, :left, [d], u in assoc(d, ^assoc_name), as: ^alias_name)
    end
  end

  @doc """
  Retrieves a single drug by its ID.
  """
  def get_drug(id), do: Repo.get(Drug, id)

  @doc """
  Retrieves a single drug by its unique code.
  """
  def get_drug_by_code(code) do
    Repo.get_by(Drug, code: code)
  end

  def change_drug(%Drug{} = drug, attrs, current_user) do
    Drug.changeset(drug, attrs, current_user)
  end

  def change_drug(%Drug{} = drug, current_user) do
    Drug.changeset(drug, %{}, current_user)
  end

  def change_drug(attrs, current_user) when is_map(attrs) do
    Drug.changeset(%Drug{}, attrs, current_user)
  end

  def create_drug(attrs \\ %{}, current_user) do
    %Drug{}
    |> change_drug(attrs, current_user)
    |> Repo.insert()
  end

  def update_drug(%Drug{} = drug, attrs, current_user) do
    drug
    |> change_drug(attrs, current_user)
    |> Repo.update()
  end
end
