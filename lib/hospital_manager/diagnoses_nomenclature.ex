defmodule HospitalManager.DiagnosesNomenclature do
  @moduledoc """
  Diagnoses context module.
  """

  alias HospitalManager.Nomenclatures.Diagnosis
  alias HospitalManager.Repo
  alias HospitalManager.Utils.QueryHelpers
  import Ecto.Query, warn: false
  import HospitalManager.Utils.AuditQueryHelpers
  import HospitalManager.Utils.QueryHelpers, only: [maybe_filter: 3]
  require Logger

  @batch_size 15
  @default_page_size 15

  @doc """
  Gets a single diagnosis.
  """
  def get_diagnosis(id) do
    Repo.get(Diagnosis, id)
  end

  @doc """
  Upserts a list of %{code, name, entity_level, parent_code} maps.
  Optionally takes a current_user for audit tracking.
  """
  @spec upsert_diagnoses([map()], HospitalManager.Accounts.User.t() | nil) ::
          {:ok, non_neg_integer(), [any()]}
  def upsert_diagnoses(list, current_user \\ nil) do
    Logger.info("Upserting #{length(list)} diagnoses in batches of #{@batch_size}...")

    initial_acc = %{successful_inserts: 0, errors: []}

    result_acc =
      list
      |> Enum.chunk_every(@batch_size)
      |> Enum.with_index(1)
      |> Enum.reduce(initial_acc, &process_diagnosis_batch(&1, &2, current_user))

    Logger.info(
      "Upsert complete. Inserted/updated: #{result_acc.successful_inserts}. Errors: #{inspect(result_acc.errors)}"
    )

    {:ok, result_acc.successful_inserts, result_acc.errors}
  end

  defp process_diagnosis_batch({batch, batch_number}, acc, _current_user) do
    Logger.info("Processing batch ##{batch_number} with #{Enum.count(batch)} diagnoses.")

    now = DateTime.utc_now() |> DateTime.truncate(:second)

    entries =
      Enum.map(batch, fn m ->
        m
        |> Map.put(:inserted_at, now)
        |> Map.put(:updated_at, now)
      end)

    case Repo.transaction(fn ->
           Repo.insert_all(Diagnosis, entries,
             on_conflict: :replace_all,
             conflict_target: :code,
             returning: false
           )
         end) do
      {:ok, {count, _}} when is_integer(count) ->
        Logger.info("Batch ##{batch_number}: Inserted/updated #{count} records.")
        %{acc | successful_inserts: acc.successful_inserts + count}

      {:ok, count} when is_integer(count) ->
        Logger.info("Batch ##{batch_number}: Inserted/updated #{count} records (no tuple).")
        %{acc | successful_inserts: acc.successful_inserts + count}

      {:ok, _other} ->
        new_errors = acc.errors ++ [{batch_number, "Unexpected result from insert_all"}]
        %{acc | errors: new_errors}

      {:error, reason} ->
        new_errors = acc.errors ++ [{batch_number, reason}]
        %{acc | errors: new_errors}
    end
  end

  @doc """
  Lists diagnoses with filtering, sorting, and pagination.
  """
  @spec list_diagnoses(map(), keyword()) :: Scrivener.Page.t()
  def list_diagnoses(params \\ %{}, opts \\ []) do
    params =
      params
      |> Map.put_new("page", 1)
      |> Map.put_new("page_size", @default_page_size)

    allowed_fields = [:code, :name, :entity_level, :parent_code, :inserted_by, :updated_by]
    sort_by = QueryHelpers.get_sort_by(params["sort_by"], allowed_fields, :code)
    sort_direction = QueryHelpers.get_sort_direction(params["sort_direction"])

    base_preloads = [:inserted_by, :updated_by]
    additional_preloads = Keyword.get(opts, :preloads, [])
    all_preloads = Enum.uniq(base_preloads ++ additional_preloads)

    from(d in Diagnosis)
    |> maybe_apply_filters(params)
    |> apply_sorting(sort_by, sort_direction)
    |> preload(^all_preloads)
    |> Repo.paginate(params)
  end

  defp maybe_apply_filters(query, params) do
    query
    |> maybe_filter(:code, Map.get(params, "search_code", ""))
    |> maybe_filter(:name, Map.get(params, "search_name", ""))
    |> maybe_filter(:parent_code, Map.get(params, "search_parent_code", ""))
    |> filter_by_diagnoses_audit_user(params["search_inserted_by"], :inserted_by)
    |> filter_by_diagnoses_audit_user(params["search_updated_by"], :updated_by)
  end

  defp filter_by_diagnoses_audit_user(query, term, _assoc_name) when term in [nil, ""], do: query

  defp filter_by_diagnoses_audit_user(query, term, assoc_name) do
    alias_name = get_user_alias(assoc_name)

    query
    |> maybe_join_diagnoses_audit_user(assoc_name)
    |> where(
      [d, {^alias_name, u}],
      ilike(
        fragment("CONCAT(COALESCE(?, ''), ' ', COALESCE(?, ''))", u.first_name, u.last_name),
        ^"%#{term}%"
      ) or
        ilike(u.email, ^"%#{term}%")
    )
  end

  defp apply_sorting(query, sort_by, sort_direction) do
    case sort_by do
      :inserted_by ->
        query
        |> maybe_join_diagnoses_audit_user(:inserted_by)
        |> order_by(
          [d, inserted_by_user: u],
          [
            {^sort_direction,
             fragment("CONCAT(COALESCE(?, ''), ' ', COALESCE(?, ''))", u.first_name, u.last_name)}
          ]
        )

      :updated_by ->
        query
        |> maybe_join_diagnoses_audit_user(:updated_by)
        |> order_by(
          [d, updated_by_user: u],
          [
            {^sort_direction,
             fragment("CONCAT(COALESCE(?, ''), ' ', COALESCE(?, ''))", u.first_name, u.last_name)}
          ]
        )

      field
      when field in [:code, :name, :entity_level, :parent_code, :inserted_at, :updated_at] ->
        order_by(query, [d], [{^sort_direction, field(d, ^field)}])

      _ ->
        order_by(query, [d], [{:asc, :code}])
    end
  end

  defp maybe_join_diagnoses_audit_user(query, assoc_name) do
    alias_name = get_user_alias(assoc_name)

    if has_named_binding?(query, alias_name) do
      query
    else
      join(query, :left, [d], u in assoc(d, ^assoc_name), as: ^alias_name)
    end
  end

  @doc """
  Gets a diagnosis by ID.
  """
  @spec get_diagnosis!(integer()) :: Diagnosis.t()
  def get_diagnosis!(id), do: Repo.get!(Diagnosis, id)

  @doc """
  Gets a diagnosis by code.
  """
  @spec get_diagnosis_by_code(String.t()) :: Diagnosis.t() | nil
  def get_diagnosis_by_code(code) when is_binary(code) do
    Repo.get_by(Diagnosis, code: code)
  end

  @doc """
  Returns an Ecto changeset for a Diagnosis (for forms).
  """
  def change_diagnosis(%Diagnosis{} = diagnosis, params \\ %{}, current_user \\ nil) do
    Diagnosis.changeset(diagnosis, params, current_user)
  end

  @doc """
  Creates a new diagnosis.
  """
  @spec create_diagnosis(map(), any()) :: {:ok, Diagnosis.t()} | {:error, Ecto.Changeset.t()}
  def create_diagnosis(attrs, current_user \\ nil) do
    %Diagnosis{}
    |> change_diagnosis(attrs, current_user)
    |> Repo.insert()
  end

  @doc """
  Updates a diagnosis.
  """
  @spec update_diagnosis(Diagnosis.t(), map(), any()) ::
          {:ok, Diagnosis.t()} | {:error, Ecto.Changeset.t()}
  def update_diagnosis(%Diagnosis{} = diagnosis, attrs, current_user \\ nil) do
    diagnosis
    |> change_diagnosis(attrs, current_user)
    |> Repo.update()
  end

  @doc """
  Deletes a diagnosis.
  """
  @spec delete_diagnosis(Diagnosis.t()) :: {:ok, Diagnosis.t()} | {:error, Ecto.Changeset.t()}
  def delete_diagnosis(%Diagnosis{} = diagnosis) do
    Repo.delete(diagnosis)
  end
end
