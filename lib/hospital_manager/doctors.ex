defmodule HospitalManager.Doctors do
  @moduledoc """
  Context for managing hospital-employed doctors.
  """
  import Ecto.Query, warn: false
  import HospitalManager.Utils.AuditQueryHelpers
  alias HospitalManager.Doctors.Doctor
  alias HospitalManager.MedicalDoctorsNomenclature
  alias HospitalManager.Nomenclature.MedicalDoctor
  alias HospitalManager.Nomenclature.Speciality
  alias HospitalManager.Repo
  alias HospitalManager.SpecialitiesNomenclature
  alias HospitalManager.Utils.QueryHelpers

  @doc """
  Returns a paginated list of employed doctors, preloading associations.
  Accepts params: %{"page" => n, "page_size" => n, "search_full_name" => "...", "sort_by" => "...", "sort_direction" => "asc|desc"}
  """
  def list_doctors_with_preloads(params \\ %{}) do
    page_num = parse_page_param(params["page"], 1)
    page_size = parse_page_param(params["page_size"], 15)

    allowed_sort_fields = [
      :inserted_at,
      :full_name,
      :stencil,
      :speciality_code,
      :speciality_name,
      :inserted_by,
      :updated_by
    ]

    sort_by = QueryHelpers.get_sort_by(params["sort_by"], allowed_sort_fields, :inserted_at)
    sort_direction = QueryHelpers.get_sort_direction(params["sort_direction"])

    base_query =
      from d in Doctor,
        join: md in assoc(d, :medical_doctor),
        left_join: s in assoc(d, :speciality),
        where: is_nil(d.deleted_at),
        preload: [:medical_doctor, :speciality, :inserted_by, :updated_by]

    query = apply_search_filters(base_query, params)

    query = apply_sorting(query, sort_by, sort_direction)

    Repo.paginate(query, page: page_num, page_size: page_size)
  end

  defp apply_search_filters(query, params) do
    query
    |> filter_by_full_name(params["search_full_name"])
    |> filter_by_speciality_code(params["search_speciality_code"])
    |> filter_by_speciality_name(params["search_speciality_name"])
    |> filter_by_user(params["search_inserted_by"], :inserted_by)
    |> filter_by_user(params["search_updated_by"], :updated_by)
  end

  defp filter_by_full_name(query, value) when value in [nil, ""], do: query

  defp filter_by_full_name(query, name) do
    pattern = "%#{name}%"

    from [d, md, s] in query,
      where: ilike(md.full_name, ^pattern)
  end

  defp filter_by_speciality_code(query, value) when value in [nil, ""], do: query

  defp filter_by_speciality_code(query, code) do
    pattern = "%#{code}%"

    from [d, md, s] in query,
      where: ilike(s.code, ^pattern)
  end

  defp filter_by_speciality_name(query, value) when value in [nil, ""], do: query

  defp filter_by_speciality_name(query, name) do
    pattern = "%#{name}%"

    from [d, md, s] in query,
      where: ilike(s.name, ^pattern)
  end

  defp filter_by_user(query, term, _assoc_name) when term in [nil, ""], do: query

  defp filter_by_user(query, term, assoc_name) do
    alias_name = get_user_alias(assoc_name)

    query
    |> maybe_join_audit_user(assoc_name)
    |> where(
      [d, md, s, {^alias_name, u}],
      ilike(
        fragment("CONCAT(COALESCE(?, ''), ' ', COALESCE(?, ''))", u.first_name, u.last_name),
        ^"%#{term}%"
      ) or
        ilike(u.email, ^"%#{term}%")
    )
  end

  defp apply_sorting(query, sort_field, sort_direction) do
    case sort_field do
      :full_name ->
        from [d, md, s] in query,
          order_by: [{^sort_direction, md.full_name}]

      :stencil ->
        from [d, md, s] in query,
          order_by: [{^sort_direction, md.stencil}]

      :speciality_code ->
        from [d, md, s] in query,
          order_by: [{^sort_direction, s.code}]

      :speciality_name ->
        from [d, md, s] in query,
          order_by: [{^sort_direction, s.name}]

      :inserted_by ->
        query
        |> maybe_join_audit_user(:inserted_by)
        |> order_by(
          [d, md, s, inserted_by_user: u],
          [
            {^sort_direction,
             fragment("CONCAT(COALESCE(?, ''), ' ', COALESCE(?, ''))", u.first_name, u.last_name)}
          ]
        )

      :updated_by ->
        query
        |> maybe_join_audit_user(:updated_by)
        |> order_by(
          [d, md, s, updated_by_user: u],
          [
            {^sort_direction,
             fragment("CONCAT(COALESCE(?, ''), ' ', COALESCE(?, ''))", u.first_name, u.last_name)}
          ]
        )

      _ ->
        from [d, md, s] in query,
          order_by: [{^sort_direction, d.inserted_at}]
    end
  end

  defp maybe_join_audit_user(query, assoc_name) do
    alias_name = get_user_alias(assoc_name)

    if has_named_binding?(query, alias_name) do
      query
    else
      join(query, :left, [d, md, s], u in assoc(d, ^assoc_name), as: ^alias_name)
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
  Returns the list of all active doctors with basic preloads.
  """
  def list_doctors do
    from(d in Doctor,
      join: md in assoc(d, :medical_doctor),
      left_join: s in assoc(d, :speciality),
      where: is_nil(d.deleted_at),
      preload: [medical_doctor: md, speciality: s]
    )
    |> Repo.all()
  end

  @doc """
  Returns a list of doctors formatted for select dropdowns.
  """
  def list_doctors_for_select do
    list_doctors()
    |> Enum.map(fn doctor ->
      {doctor.medical_doctor.full_name, doctor.id}
    end)
  end

  @doc """
  Gets a single employed doctor by ID.
  """
  def get_doctor!(id) do
    from(d in Doctor)
    |> where([d], d.id == ^id)
    |> join(:left, [d], md in assoc(d, :medical_doctor))
    |> join(:left, [d], s in assoc(d, :speciality))
    |> join(:left, [d], u_inserted in assoc(d, :inserted_by))
    |> join(:left, [d], u_updated in assoc(d, :updated_by))
    |> preload([:medical_doctor, :speciality, :inserted_by, :updated_by])
    |> Repo.one!()
  end

  @doc """
  Creates an employed doctor.
  """
  def create_doctor(attrs, current_user \\ nil) do
    %Doctor{}
    |> Doctor.changeset(attrs, current_user)
    |> Repo.insert()
  end

  @doc """
  Updates an employed doctor.
  """
  def update_doctor(%Doctor{} = doctor, attrs, current_user \\ nil) do
    doctor
    |> Doctor.changeset(attrs, current_user)
    |> Repo.update()
  end

  @doc """
  Deletes an employed doctor.
  """
  def delete_doctor(%Doctor{} = doctor), do: Repo.delete(doctor)

  @doc """
  Soft deletes an employed doctor by setting deleted_at timestamp.
  """
  def soft_delete_doctor(%Doctor{} = doctor, current_user \\ nil) do
    doctor
    |> Doctor.changeset(
      %{
        "deleted_at" => DateTime.utc_now(),
        "deleted_by_id" => current_user && current_user.id
      },
      current_user
    )
    |> Repo.update()
  end

  @doc """
  Returns a changeset for tracking doctor changes.
  """
  def change_doctor(%Doctor{} = doctor, attrs \\ %{}) do
    Doctor.changeset(doctor, attrs)
  end

  @doc """
  Search employed doctors by full name (from nomenclature).
  """
  def search_doctors(query, params \\ %{}) do
    pattern = "%#{query}%"
    page_num = parse_page_param(params["page"], 1)
    page_size = parse_page_param(params["page_size"], 15)

    q =
      from(d in Doctor,
        join: md in assoc(d, :medical_doctor),
        where: ilike(md.full_name, ^pattern) and is_nil(d.deleted_at),
        preload: [:medical_doctor, :speciality, :inserted_by, :updated_by]
      )

    Repo.paginate(q, page: page_num, page_size: page_size)
  end

  @doc """
  Creates a doctor manually by creating the medical doctor and speciality if they don't exist.
  Expects params with: "full_name", "stencil", "speciality_code", "speciality_name"
  """
  def create_doctor_manually(params, current_user \\ nil) do
    clean_params = extract_clean_params(params)

    Repo.transaction(fn ->
      with {:ok, medical_doctor} <- create_or_get_medical_doctor(clean_params, current_user),
           {:ok, speciality} <- create_or_get_speciality(clean_params, current_user),
           {:ok, doctor} <-
             create_doctor_from_components(medical_doctor, speciality, current_user) do
        doctor
      else
        {:error, changeset} -> Repo.rollback({:error, changeset})
      end
    end)
  end

  defp extract_clean_params(params) do
    case params do
      %{"item" => nested_params} -> nested_params
      other -> other
    end
  end

  defp create_or_get_medical_doctor(params, current_user) do
    medical_doctor_params = %{
      "full_name" => params["full_name"],
      "stencil" => params["stencil"],
      "valid_from" => Date.utc_today()
    }

    MedicalDoctorsNomenclature.create_doctor(medical_doctor_params, current_user)
  end

  defp create_or_get_speciality(params, current_user) do
    speciality_params = %{
      "code" => params["speciality_code"],
      "name" => params["speciality_name"],
      "valid_from" => Date.utc_today()
    }

    case SpecialitiesNomenclature.create_speciality(speciality_params, current_user) do
      {:ok, speciality} -> {:ok, speciality}
      {:error, changeset} -> handle_speciality_creation_error(changeset, params)
    end
  end

  defp handle_speciality_creation_error(changeset, params) do
    case changeset.errors[:code] do
      {"has already been taken", _} ->
        case Repo.get_by(Speciality, code: params["speciality_code"]) do
          %Speciality{} = existing_speciality -> {:ok, existing_speciality}
          nil -> {:error, changeset}
        end

      _ ->
        {:error, changeset}
    end
  end

  defp create_doctor_from_components(medical_doctor, speciality, current_user) do
    doctor_params = %{
      "medical_doctor_id" => medical_doctor.id,
      "speciality_id" => speciality.id
    }

    create_doctor(doctor_params, current_user)
  end

  @doc """
  Creates a doctor manually with existing speciality from nomenclature.
  """
  def create_doctor_with_existing_speciality(
        full_name,
        stencil,
        speciality_id,
        current_user \\ nil
      ) do
    Repo.transaction(fn ->
      medical_doctor_params = %{
        "full_name" => full_name,
        "stencil" => stencil,
        "valid_from" => Date.utc_today()
      }

      {:ok, medical_doctor} =
        MedicalDoctorsNomenclature.create_doctor(medical_doctor_params, current_user)

      doctor_params = %{
        "medical_doctor_id" => medical_doctor.id,
        "speciality_id" => speciality_id
      }

      case create_doctor(doctor_params, current_user) do
        {:ok, doctor} -> doctor
        {:error, changeset} -> Repo.rollback({:error, changeset})
      end
    end)
  end

  @doc """
  Returns a changeset for manual doctor entry with temporary fields.
  """
  def change_doctor_manual(attrs \\ %{}) do
    data = %{
      full_name: nil,
      stencil: nil
    }

    types = %{
      full_name: :string,
      stencil: :string
    }

    {data, types}
    |> Ecto.Changeset.cast(attrs, [:full_name, :stencil])
    |> Ecto.Changeset.validate_required([:full_name, :stencil])
  end

  @doc """
  Gets a doctor with preloaded speciality association.
  Used for auto-completing department field in hospitalisations.
  """
  def get_doctor_with_speciality(id) do
    Repo.get(Doctor, id)
    |> case do
      nil -> nil
      doctor -> Repo.preload(doctor, :speciality)
    end
  end

  @doc """
  Searches for doctors by name for selection pop-ups.
  """
  def search_doctors_for_selection(query, limit \\ 20) do
    pattern = "%#{query}%"

    base_query =
      from d in Doctor,
        join: md in assoc(d, :medical_doctor),
        where: is_nil(d.deleted_at)

    filtered_query =
      if query != "" do
        from [d, md] in base_query,
          where: ilike(md.full_name, ^pattern) or ilike(md.stencil, ^pattern)
      else
        base_query
      end

    ordered_query =
      from [d, md] in filtered_query,
        order_by: [asc: md.full_name],
        select: %{
          id: d.id,
          name: md.full_name,
          stencil: md.stencil,
          valid_from: md.valid_from
        }

    from(d in ordered_query, limit: ^limit)
    |> Repo.all()
  end

  @doc """
  Searches for medical doctors by name for selection pop-ups.
  """
  def search_medical_doctors_for_selection(query_str, limit \\ 20) do
    pattern = "%#{query_str}%"

    assigned_medical_doctor_ids_query =
      from d in Doctor, select: d.medical_doctor_id

    base_query =
      from md in MedicalDoctor,
        where: md.id not in subquery(assigned_medical_doctor_ids_query)

    filtered_query =
      if query_str != "" do
        where(base_query, [md], ilike(md.full_name, ^pattern) or ilike(md.stencil, ^pattern))
      else
        base_query
      end

    query =
      from md in filtered_query,
        order_by: [asc: md.full_name],
        select: %{
          id: md.id,
          name: md.full_name,
          stencil: md.stencil
        },
        limit: ^limit

    Repo.all(query)
  end
end
