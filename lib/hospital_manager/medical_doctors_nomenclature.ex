defmodule HospitalManager.MedicalDoctorsNomenclature do
  @moduledoc """
  Doctors context module.
  """

  alias HospitalManager.Nomenclature.MedicalDoctor
  alias HospitalManager.Repo
  alias HospitalManager.Utils.QueryHelpers
  import Ecto.Query, warn: false
  import HospitalManager.Utils.AuditQueryHelpers
  import HospitalManager.Utils.QueryHelpers, only: [maybe_filter: 3]
  require Logger

  @batch_size 15
  @default_page_size 15

  @doc """
  Upserts a list of %{code, full_name, stencil, valid_from} maps.
  """
  @spec upsert_doctors([map()]) :: {:ok, non_neg_integer(), [any()]}
  def upsert_doctors(list) do
    Logger.info("Upserting #{length(list)} doctors in batches of #{@batch_size}...")

    initial_acc = %{successful_inserts: 0, errors: []}

    result_acc =
      list
      |> Enum.chunk_every(@batch_size)
      |> Enum.with_index(1)
      |> Enum.reduce(initial_acc, &process_doctor_batch/2)

    Logger.info(
      "Upsert complete. Inserted/updated: #{result_acc.successful_inserts}. Errors: #{inspect(result_acc.errors)}"
    )

    {:ok, result_acc.successful_inserts, result_acc.errors}
  end

  defp process_doctor_batch({batch, batch_number}, acc) do
    Logger.info("Processing batch ##{batch_number} with #{Enum.count(batch)} doctors.")

    now = DateTime.utc_now() |> DateTime.truncate(:second)

    entries =
      Enum.map(batch, fn m ->
        m
        |> Map.put(:inserted_at, now)
        |> Map.put(:updated_at, now)
      end)

    case Repo.transaction(fn ->
           Repo.insert_all(HospitalManager.Nomenclature.MedicalDoctor, entries,
             on_conflict: :replace_all,
             conflict_target: :stencil,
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
  Lists with optional "search_code", "search_full_name", "search_stencil", plus pagination.
  """
  @spec list_doctors(map()) :: Scrivener.Page.t()
  def list_doctors(params \\ %{}) do
    params =
      params
      |> Map.put_new("page", 1)
      |> Map.put_new("page_size", @default_page_size)

    allowed_fields = [:full_name, :stencil, :valid_from, :inserted_by, :updated_by]
    sort_by = QueryHelpers.get_sort_by(params["sort_by"], allowed_fields, :full_name)
    sort_direction = QueryHelpers.get_sort_direction(params["sort_direction"])

    base_query = from(d in MedicalDoctor, preload: [:inserted_by, :updated_by])

    filtered_query =
      base_query
      |> maybe_filter(:full_name, Map.get(params, "search_full_name", ""))
      |> maybe_filter(:stencil, Map.get(params, "search_stencil", ""))
      |> filter_by_medical_doctors_audit_user(params["search_inserted_by"], :inserted_by)
      |> filter_by_medical_doctors_audit_user(params["search_updated_by"], :updated_by)

    ordered_query = apply_sorting(filtered_query, sort_by, sort_direction)

    Repo.paginate(ordered_query, params)
  end

  defp apply_sorting(query, sort_by, sort_direction) do
    case sort_by do
      :inserted_by ->
        query
        |> maybe_join_medical_doctors_audit_user(:inserted_by)
        |> order_by(
          [d, inserted_by_user: u],
          [
            {^sort_direction,
             fragment("CONCAT(COALESCE(?, ''), ' ', COALESCE(?, ''))", u.first_name, u.last_name)}
          ]
        )

      :updated_by ->
        query
        |> maybe_join_medical_doctors_audit_user(:updated_by)
        |> order_by(
          [d, updated_by_user: u],
          [
            {^sort_direction,
             fragment("CONCAT(COALESCE(?, ''), ' ', COALESCE(?, ''))", u.first_name, u.last_name)}
          ]
        )

      _ ->
        order_by(query, [{^sort_direction, ^sort_by}])
    end
  end

  defp filter_by_medical_doctors_audit_user(query, term, _assoc_name) when term in [nil, ""],
    do: query

  defp filter_by_medical_doctors_audit_user(query, term, assoc_name) do
    alias_name = get_user_alias(assoc_name)

    query
    |> maybe_join_medical_doctors_audit_user(assoc_name)
    |> where(
      [d, {^alias_name, u}],
      ilike(
        fragment("CONCAT(COALESCE(?, ''), ' ', COALESCE(?, ''))", u.first_name, u.last_name),
        ^"%#{term}%"
      ) or
        ilike(u.email, ^"%#{term}%")
    )
  end

  defp maybe_join_medical_doctors_audit_user(query, assoc_name) do
    alias_name = get_user_alias(assoc_name)

    if has_named_binding?(query, alias_name) do
      query
    else
      join(query, :left, [d], u in assoc(d, ^assoc_name), as: ^alias_name)
    end
  end

  @doc """
  Returns an Ecto changeset for a Doctor (for forms).
  """
  def change_doctor(%MedicalDoctor{} = doctor, params, current_user) do
    MedicalDoctor.changeset(doctor, params, current_user)
  end

  @doc """
  Retrieves a single Doctor by its ID.
  """
  def get_doctor_by_id(id), do: Repo.get(MedicalDoctor, id)

  @doc """
  Creates a new Doctor from params (map with string keys).
  Returns {:ok, doctor} or {:error, changeset}.
  """
  def create_doctor(params, current_user) do
    %MedicalDoctor{}
    |> change_doctor(params, current_user)
    |> Repo.insert()
  end

  @doc """
  Updates an existing Doctor from params (map with string keys).
  Returns {:ok, doctor} or {:error, changeset}.
  """
  def update_doctor(%MedicalDoctor{} = doctor, params, current_user) do
    doctor
    |> change_doctor(params, current_user)
    |> Repo.update()
  end
end
