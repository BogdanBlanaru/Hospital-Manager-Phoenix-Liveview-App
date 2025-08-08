defmodule HospitalManager.SpecialitiesNomenclature do
  @moduledoc """
  Specialities context module.
  """

  alias HospitalManager.Nomenclature.Speciality
  alias HospitalManager.Repo
  import Ecto.Query, warn: false
  import HospitalManager.Utils.AuditQueryHelpers
  import HospitalManager.Utils.QueryHelpers, only: [maybe_filter: 3]
  require Logger

  @batch_size 15
  @default_page_size 15

  @doc """
  Upserts a list of %{code, name, valid_from} maps.
  """
  @spec upsert_specialities([map()]) :: {:ok, non_neg_integer(), [any()]}
  def upsert_specialities(list) do
    total = length(list)

    Logger.info("Upserting #{total} specialities in batches of #{@batch_size}...")

    initial_acc = %{successful_inserts: 0, errors: []}

    result_acc =
      list
      |> Enum.chunk_every(@batch_size)
      |> Enum.with_index(1)
      |> Enum.reduce(initial_acc, &process_speciality_batch/2)

    Logger.info(
      "Upsert complete. Inserted/updated: #{result_acc.successful_inserts}. Errors: #{inspect(result_acc.errors)}"
    )

    {:ok, result_acc.successful_inserts, result_acc.errors}
  end

  defp process_speciality_batch({batch, batch_number}, acc) do
    Logger.info("Processing batch ##{batch_number} with #{Enum.count(batch)} specialities.")

    now = DateTime.utc_now() |> DateTime.truncate(:second)

    entries =
      Enum.map(batch, fn m ->
        m
        |> Map.put(:inserted_at, now)
        |> Map.put(:updated_at, now)
      end)

    case Repo.transaction(fn ->
           Repo.insert_all(HospitalManager.Nomenclature.Speciality, entries,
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

  @doc """
  Lists with optional "search_code" and "search_name", plus pagination.
  """
  @spec list_specialities(map()) :: Scrivener.Page.t()
  def list_specialities(params \\ %{}) do
    params =
      params
      |> Map.put_new("page", 1)
      |> Map.put_new("page_size", @default_page_size)

    sort_by = get_sort_by(params["sort_by"])
    sort_direction = get_sort_direction(params["sort_direction"])

    base_query = from(s in Speciality, preload: [:inserted_by, :updated_by])

    filtered_query =
      base_query
      |> maybe_filter(:code, Map.get(params, "search_code", ""))
      |> maybe_filter(:name, Map.get(params, "search_name", ""))
      |> filter_by_specialities_audit_user(params["search_inserted_by"], :inserted_by)
      |> filter_by_specialities_audit_user(params["search_updated_by"], :updated_by)

    ordered_query = apply_sorting(filtered_query, sort_by, sort_direction)

    Repo.paginate(ordered_query, params)
  end

  @doc """
  Searches for specialities by name for selection pop-ups.
  """
  def search_specialities_for_selection(query) do
    pattern = "%#{query}%"

    from(s in HospitalManager.Nomenclature.Speciality,
      where: ilike(s.name, ^pattern),
      limit: 10,
      select: %{name: s.name}
    )
    |> Repo.all()
  end

  defp apply_sorting(query, sort_by, sort_direction) do
    case sort_by do
      :inserted_by ->
        query
        |> maybe_join_specialities_audit_user(:inserted_by)
        |> order_by(
          [s, inserted_by_user: u],
          [
            {^sort_direction,
             fragment("CONCAT(COALESCE(?, ''), ' ', COALESCE(?, ''))", u.first_name, u.last_name)}
          ]
        )

      :updated_by ->
        query
        |> maybe_join_specialities_audit_user(:updated_by)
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

  defp maybe_join_specialities_audit_user(query, assoc_name) do
    alias_name = get_user_alias(assoc_name)

    if has_named_binding?(query, alias_name) do
      query
    else
      join(query, :left, [s], u in assoc(s, ^assoc_name), as: ^alias_name)
    end
  end

  defp get_sort_by("code"), do: :code
  defp get_sort_by("name"), do: :name
  defp get_sort_by("valid_from"), do: :valid_from
  defp get_sort_by("inserted_by"), do: :inserted_by
  defp get_sort_by("updated_by"), do: :updated_by
  defp get_sort_by(_), do: :code

  defp get_sort_direction(dir) when dir in ["asc", :asc], do: :asc
  defp get_sort_direction(dir) when dir in ["desc", :desc], do: :desc
  defp get_sort_direction(_), do: :asc

  defp filter_by_specialities_audit_user(query, term, _assoc_name) when term in [nil, ""],
    do: query

  defp filter_by_specialities_audit_user(query, term, assoc_name) do
    alias_name = get_user_alias(assoc_name)

    query
    |> maybe_join_specialities_audit_user(assoc_name)
    |> where(
      [s, {^alias_name, u}],
      ilike(
        fragment("CONCAT(COALESCE(?, ''), ' ', COALESCE(?, ''))", u.first_name, u.last_name),
        ^"%#{term}%"
      ) or
        ilike(u.email, ^"%#{term}%")
    )
  end

  @doc "Retrieves a single Speciality by its code."
  def get_speciality(code), do: Repo.get(Speciality, code)

  @doc "Returns an Ecto changeset for a Speciality (for forms)."
  def change_speciality(%Speciality{} = spec, params, current_user) do
    Speciality.changeset(spec, params, current_user)
  end

  @doc "Retrieves a single Speciality by its ID."
  def get_speciality_by_id(id) do
    Repo.get(Speciality, id)
  end

  @doc """
  Creates a new Speciality from params (map with string keys).
  Returns {:ok, speciality} or {:error, changeset}.
  """
  def create_speciality(params, current_user) do
    %Speciality{}
    |> change_speciality(params, current_user)
    |> Repo.insert()
  end

  @doc """
  Updates an existing Speciality from params (map with string keys).
  Returns {:ok, speciality} or {:error, changeset}.
  """
  def update_speciality(%Speciality{} = spec, params, current_user) do
    spec
    |> change_speciality(params, current_user)
    |> Repo.update()
  end
end
