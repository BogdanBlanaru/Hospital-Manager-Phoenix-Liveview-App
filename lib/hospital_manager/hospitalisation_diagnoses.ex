defmodule HospitalManager.HospitalisationDiagnoses do
  @moduledoc """
  Context for managing hospitalisation diagnoses.
  """
  import Ecto.Query, warn: false
  import HospitalManager.Utils.AuditQueryHelpers

  alias HospitalManager.Hospitalisations.HospitalisationDiagnosis
  alias HospitalManager.Nomenclatures.Diagnosis
  alias HospitalManager.Repo
  alias HospitalManager.Utils.QueryHelpers

  @page_size 15

  @doc """
  Lists all diagnoses for a specific hospitalisation grouped by type.
  """
  def list_diagnoses_for_hospitalisation(hospitalisation_id) do
    from(hd in HospitalisationDiagnosis,
      where: hd.hospitalisation_id == ^hospitalisation_id,
      left_join: d in assoc(hd, :diagnosis),
      preload: [:diagnosis, :inserted_by, :updated_by],
      order_by: [asc: hd.diagnosis_type, asc: hd.inserted_at]
    )
    |> Repo.all()
    |> Enum.group_by(& &1.diagnosis_type)
  end

  @doc """
  Gets diagnoses for a hospitalisation paginated with filtering and sorting.
  """
  def list_hospitalisation_diagnoses(hospitalisation_id, params \\ %{}) do
    sort_by = String.to_atom(params["sort_by"] || "diagnosis_type")
    sort_direction = QueryHelpers.get_sort_direction(params["sort_direction"])
    page_number = QueryHelpers.get_page_number(params["page"])

    query =
      from(hd in HospitalisationDiagnosis)
      |> where([hd], hd.hospitalisation_id == ^hospitalisation_id)
      |> join(:left, [hd], d in assoc(hd, :diagnosis), as: :diagnosis)
      |> apply_filters(params)
      |> apply_sorting(sort_by, sort_direction)
      |> select([hd, diagnosis: d], %{
        hd
        | diagnosis: d
      })

    page = Repo.paginate(query, page: page_number, page_size: @page_size)

    preloaded_entries =
      Repo.preload(page.entries, [:inserted_by, :updated_by])

    %{page | entries: preloaded_entries}
  end

  @doc """
  Gets a single hospitalisation diagnosis.
  """
  def get_hospitalisation_diagnosis!(id) do
    Repo.get!(HospitalisationDiagnosis, id)
    |> Repo.preload([:diagnosis, :hospitalisation, :inserted_by, :updated_by])
  end

  @doc """
  Creates a hospitalisation diagnosis.
  """
  def create_hospitalisation_diagnosis(attrs, current_user \\ nil) do
    %HospitalisationDiagnosis{}
    |> HospitalisationDiagnosis.changeset(attrs, current_user)
    |> Repo.insert()
  end

  @doc """
  Updates a hospitalisation diagnosis.
  """
  def update_hospitalisation_diagnosis(
        %HospitalisationDiagnosis{} = diagnosis,
        attrs,
        current_user
      ) do
    diagnosis
    |> HospitalisationDiagnosis.changeset(attrs, current_user)
    |> Repo.update()
  end

  @doc """
  Deletes a hospitalisation diagnosis.
  """
  def delete_hospitalisation_diagnosis(%HospitalisationDiagnosis{} = diagnosis) do
    Repo.delete(diagnosis)
  end

  @doc """
  Returns a changeset for tracking hospitalisation diagnosis changes.
  """
  def change_hospitalisation_diagnosis(
        %HospitalisationDiagnosis{} = diagnosis,
        attrs \\ %{},
        current_user \\ nil
      ) do
    HospitalisationDiagnosis.changeset(diagnosis, attrs, current_user)
  end

  @doc """
  Searches diagnoses for selection popup (used in autocomplete).
  """
  def search_diagnoses_for_selection(query, limit \\ 20) do
    pattern = "%#{query}%"

    from(d in Diagnosis,
      where: ilike(d.name, ^pattern) or ilike(d.code, ^pattern),
      order_by: [asc: d.code],
      limit: ^limit,
      select: %{id: d.id, code: d.code, name: d.name}
    )
    |> Repo.all()
  end

  @doc """
  Returns options for diagnosis types.
  """
  def diagnosis_type_options do
    [
      {"Internal", "internal"},
      {"Principal", "principal"},
      {"Principal 2", "principal_2"},
      {"Discharge", "discharge"},
      {"72 Hour", "72_hour"},
      {"Secondary", "secondary"}
    ]
  end

  defp apply_filters(query, params) do
    query
    |> maybe_where(params["search_type"], fn q, type ->
      where(q, [hd], hd.diagnosis_type == ^type)
    end)
    |> maybe_where(params["search_code"], fn q, code ->
      where(
        q,
        [hd, diagnosis: d],
        ilike(d.code, ^"%#{code}%") or ilike(hd.custom_code, ^"%#{code}%")
      )
    end)
    |> maybe_where(params["search_name"], fn q, name ->
      where(
        q,
        [hd, diagnosis: d],
        ilike(d.name, ^"%#{name}%") or ilike(hd.custom_name, ^"%#{name}%")
      )
    end)
    |> maybe_filter_by_user(params["search_inserted_by"], :inserted_by)
    |> maybe_filter_by_user(params["search_updated_by"], :updated_by)
  end

  defp apply_sorting(query, sort_by, sort_direction) do
    case sort_by do
      :diagnosis_code ->
        order_by(query, [hd, diagnosis: d], {^sort_direction, coalesce(d.code, hd.custom_code)})

      :diagnosis_name ->
        order_by(query, [hd, diagnosis: d], {^sort_direction, coalesce(d.name, hd.custom_name)})

      :inserted_by ->
        apply_audit_sorting(query, sort_by, sort_direction)

      :updated_by ->
        apply_audit_sorting(query, sort_by, sort_direction)

      field when field in [:diagnosis_type, :notes, :inserted_at] ->
        order_by(query, [hd], {^sort_direction, field(hd, ^field)})

      _ ->
        order_by(query, [hd], {^sort_direction, :diagnosis_type})
    end
  end

  defp maybe_where(query, nil, _), do: query
  defp maybe_where(query, "", _), do: query
  defp maybe_where(query, value, func), do: func.(query, value)
end
