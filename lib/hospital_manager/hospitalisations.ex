defmodule HospitalManager.Hospitalisations do
  @moduledoc """
  The context for managing Hospitalisations.
  """
  import Ecto.Query, warn: false
  import HospitalManager.Utils.AuditQueryHelpers
  use Gettext, backend: HospitalManagerWeb.Gettext

  alias HospitalManager.Hospitalisations.Hospitalisation
  alias HospitalManager.Repo
  alias HospitalManager.Utils.QueryHelpers

  @doc """
  Returns the list of hospitalisations, preloading data for the index page.
  """
  def list_hospitalisations do
    from(h in Hospitalisation)
    |> order_by([h], desc: h.admission_date)
    |> preload([
      :department,
      patient: [:user],
      doctor: [:medical_doctor],
      inserted_by: [],
      updated_by: []
    ])
    |> Repo.all()
  end

  @doc """
  Returns a paginated list of hospitalisations with filtering and sorting.
  """
  def list_hospitalisations_paginated(params \\ %{}) do
    page_num = parse_page_param(params["page"], 1)
    page_size = parse_page_param(params["page_size"], 15)

    allowed_sort_fields = [
      :admission_date,
      :discharge_date,
      :type,
      :department,
      :inserted_by,
      :updated_by
    ]

    sort_by = QueryHelpers.get_sort_by(params["sort_by"], allowed_sort_fields, :admission_date)
    sort_direction = QueryHelpers.get_sort_direction(params["sort_direction"])

    base_query = from(h in Hospitalisation)

    query = apply_base_joins(base_query)

    query = apply_filters(query, params)

    query = apply_sorting(query, sort_by, sort_direction)

    query =
      preload(query, [
        :department,
        patient: [:user],
        doctor: [:medical_doctor],
        inserted_by: [],
        updated_by: []
      ])

    Repo.paginate(query, page: page_num, page_size: page_size)
  end

  defp apply_base_joins(query) do
    query
    |> join(:left, [h], p in assoc(h, :patient), as: :patient)
    |> join(:left, [h, patient: p], u in assoc(p, :user), as: :patient_user)
    |> join(:left, [h], d in assoc(h, :doctor), as: :doctor)
    |> join(:left, [h, doctor: d], md in assoc(d, :medical_doctor), as: :medical_doctor)
  end

  defp apply_filters(query, params) do
    query
    |> filter_by_patient_name(params["search_patient_name"])
    |> filter_by_doctor_name(params["search_doctor_name"])
    |> filter_by_number(params["search_number"])
    |> filter_by_type(params["search_type"])
    |> filter_by_department(params["search_department"])
    |> filter_by_audit_user(params["search_inserted_by"], :inserted_by)
    |> filter_by_audit_user(params["search_updated_by"], :updated_by)
  end

  defp filter_by_patient_name(query, value) when value in [nil, ""], do: query

  defp filter_by_patient_name(query, name) do
    pattern = "%#{name}%"

    where(
      query,
      [h, patient: p, patient_user: u, doctor: d, medical_doctor: md],
      ilike(
        fragment("CONCAT(COALESCE(?, ''), ' ', COALESCE(?, ''))", u.first_name, u.last_name),
        ^pattern
      )
    )
  end

  defp filter_by_doctor_name(query, value) when value in [nil, ""], do: query

  defp filter_by_doctor_name(query, name) do
    pattern = "%#{name}%"

    where(
      query,
      [h, patient: p, patient_user: u, doctor: d, medical_doctor: md],
      ilike(md.full_name, ^pattern)
    )
  end

  defp filter_by_number(query, value) when value in [nil, ""], do: query

  defp filter_by_number(query, number) do
    pattern = "%#{number}%"
    where(query, [h], ilike(h.number, ^pattern))
  end

  defp filter_by_type(query, value) when value in [nil, ""], do: query

  defp filter_by_type(query, type) do
    case type do
      "day" ->
        where(query, [h], h.type == :day)

      "continuous" ->
        where(query, [h], h.type == :continuous)

      _ ->
        pattern = "%#{type}%"
        where(query, [h], ilike(fragment("CAST(? AS TEXT)", h.type), ^pattern))
    end
  end

  defp filter_by_department(query, value) when value in [nil, ""], do: query

  defp filter_by_department(query, department_name) do
    pattern = "%#{department_name}%"

    query
    |> join(:left, [h], dept in assoc(h, :department), as: :department)
    |> where([..., department: dept], ilike(dept.name, ^pattern))
  end

  defp filter_by_audit_user(query, term, _assoc_name) when term in [nil, ""], do: query

  defp filter_by_audit_user(query, term, assoc_name) do
    alias_name = get_user_alias(assoc_name)

    query
    |> maybe_join_hosp_audit_user(assoc_name)
    |> where(
      [..., {^alias_name, audit_user}],
      ilike(
        fragment(
          "CONCAT(COALESCE(?, ''), ' ', COALESCE(?, ''))",
          audit_user.first_name,
          audit_user.last_name
        ),
        ^"%#{term}%"
      ) or
        ilike(audit_user.email, ^"%#{term}%")
    )
  end

  defp apply_sorting(query, sort_field, sort_direction) do
    case sort_field do
      :patient_name ->
        order_by(query, [h, patient: p, patient_user: u, doctor: d, medical_doctor: md], [
          {^sort_direction,
           fragment("CONCAT(COALESCE(?, ''), ' ', COALESCE(?, ''))", u.first_name, u.last_name)}
        ])

      :doctor_name ->
        order_by(query, [h, patient: p, patient_user: u, doctor: d, medical_doctor: md], [
          {^sort_direction, md.full_name}
        ])

      :department ->
        query
        |> join(:left, [h], dept in assoc(h, :department), as: :department)
        |> order_by([..., department: dept], [{^sort_direction, dept.name}])

      :inserted_by ->
        query
        |> maybe_join_hosp_audit_user(:inserted_by)
        |> order_by(
          [..., inserted_by_user: audit_user],
          [
            {^sort_direction,
             fragment(
               "CONCAT(COALESCE(?, ''), ' ', COALESCE(?, ''))",
               audit_user.first_name,
               audit_user.last_name
             )}
          ]
        )

      :updated_by ->
        query
        |> maybe_join_hosp_audit_user(:updated_by)
        |> order_by(
          [..., updated_by_user: audit_user],
          [
            {^sort_direction,
             fragment(
               "CONCAT(COALESCE(?, ''), ' ', COALESCE(?, ''))",
               audit_user.first_name,
               audit_user.last_name
             )}
          ]
        )

      field when field in [:admission_date, :discharge_date, :type, :department, :number] ->
        order_by(query, [h], [{^sort_direction, field(h, ^field)}])

      _ ->
        order_by(query, [h], [{^sort_direction, :admission_date}])
    end
  end

  defp maybe_join_hosp_audit_user(query, assoc_name) do
    alias_name = get_user_alias(assoc_name)

    if has_named_binding?(query, alias_name) do
      query
    else
      join(query, :left, [h], audit_user in assoc(h, ^assoc_name), as: ^alias_name)
    end
  end

  defp parse_page_param(nil, default), do: default

  defp parse_page_param(val, default) when is_binary(val) do
    case Integer.parse(val) do
      {n, ""} when n > 0 -> n
      _ -> default
    end
  end

  defp parse_page_param(val, _default) when is_integer(val) and val > 0, do: val
  defp parse_page_param(_, default), do: default

  @doc """
  Gets a single hospitalisation with all preloads for the detail page.

  Raises `Ecto.NoResultsError` if the hospitalisation does not exist.
  """
  def get_hospitalisation_details!(id) do
    Repo.get!(Hospitalisation, id)
    |> Repo.preload(
      patient: [:user, :county, :city, :insurance_house],
      doctor: [:medical_doctor, :speciality],
      inserted_by: [],
      updated_by: []
    )
  end

  @doc """
  Creates a hospitalisation.
  """
  def create_hospitalisation(attrs \\ %{}, current_user \\ nil) do
    %Hospitalisation{}
    |> Hospitalisation.changeset(attrs, current_user)
    |> Repo.insert()
  end

  @doc """
  Updates a hospitalisation.
  """
  def update_hospitalisation(%Hospitalisation{} = hospitalisation, attrs, current_user) do
    hospitalisation
    |> Hospitalisation.changeset(attrs, current_user)
    |> Repo.update()
  end

  @doc """
  A wrapper for the changeset function.
  """
  def change_hospitalisation(%Hospitalisation{} = hospitalisation, attrs \\ %{}) do
    Hospitalisation.changeset(hospitalisation, attrs)
  end

  def change_hospitalisation(%Hospitalisation{} = hospitalisation, attrs, current_user) do
    Hospitalisation.changeset(hospitalisation, attrs, current_user)
  end

  @doc """
  Returns a list of hospitalisation types for select fields.
  """
  def list_types_for_select do
    [
      {gettext("Day"), :day},
      {gettext("Continuous"), :continuous}
    ]
  end

  @doc """
  Returns a list of departments for select fields.
  """
  def list_departments_for_select do
    import Ecto.Query

    HospitalManager.Departments.Department
    |> order_by(:name)
    |> Repo.all()
    |> Enum.map(&{&1.name, &1.id})
  end
end
