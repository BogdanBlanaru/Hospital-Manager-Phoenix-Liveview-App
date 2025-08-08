defmodule HospitalManager.Patients do
  @moduledoc """
  The Patients context.
  """

  import Ecto.Query, warn: false
  alias HospitalManager.Accounts
  alias HospitalManager.Accounts.User
  alias HospitalManager.Addresses.City
  alias HospitalManager.Addresses.County
  alias HospitalManager.Constants
  alias HospitalManager.InsuranceHouse
  alias HospitalManager.Patients.Patient
  alias HospitalManager.Repo
  alias HospitalManager.Utils.UserUtils

  @doc """
  Returns the list of patients, applying optional filters, sorting, and pagination.
  """
  def list_patients(filters \\ %{}, opts \\ [])

  def list_patients(filters, opts) when is_map(filters) and is_list(opts) do
    sort_by = Keyword.get(opts, :sort_by, :last_name)
    sort_direction = Keyword.get(opts, :sort_direction, :asc)

    base_query =
      Patient
      |> from(as: :p)
      |> join(:inner, [p: p], u in User, on: u.id == p.user_id, as: :u)
      |> join(:left, [p: p], ih in InsuranceHouse, on: ih.id == p.insurance_house_id, as: :ih)
      |> join(:left, [p: p], c in City, on: c.id == p.city_id, as: :c)
      |> join(:left, [p: p], co in County, on: co.id == p.county_id, as: :co)
      |> where([u: u], u.status != ^"deleted")
      |> apply_filters(filters)
      |> order_by_field(sort_by, sort_direction)
      |> preload(
        [p: p, u: u, ih: ih, c: c, co: co],
        user: u,
        insurance_house: ih,
        city: c,
        county: co,
        inserted_by: [],
        updated_by: []
      )

    if Keyword.has_key?(opts, :page) do
      Repo.paginate(base_query, opts)
    else
      Repo.all(base_query)
    end
  end

  @doc """
  Searches for patients by name for selection pop-ups.
  """
  def search_patients_for_selection(query_str, limit \\ 20) do
    import Ecto.Query
    pattern = "%#{query_str}%"

    base_query = from p in Patient, join: u in assoc(p, :user)

    filtered_query =
      if query_str != "" do
        where(
          base_query,
          [_p, u],
          ilike(fragment("? || ' ' || ?", u.first_name, u.last_name), ^pattern)
        )
      else
        base_query
      end

    query =
      from [p, u] in filtered_query,
        order_by: fragment("? || ' ' || ?", u.first_name, u.last_name),
        select: %{
          id: p.id,
          name: fragment("? || ' ' || ?", u.first_name, u.last_name),
          pid: p.pid
        },
        limit: ^limit

    Repo.all(query)
  end

  defp apply_filters(query, filters) do
    Enum.reduce(filters, query, fn
      {"search_first_name", val}, q when is_binary(val) and val != "" ->
        where(q, [u: u], ilike(u.first_name, ^"%#{val}%"))

      {"search_last_name", val}, q when is_binary(val) and val != "" ->
        where(q, [u: u], ilike(u.last_name, ^"%#{val}%"))

      {"search_pid", val}, q when is_binary(val) and val != "" ->
        where(q, [p: p], ilike(p.pid, ^"%#{val}%"))

      {"search_insurance_house_id", val}, q when is_binary(val) and val != "" ->
        case Integer.parse(val) do
          {int_id, ""} ->
            where(q, [p: p], p.insurance_house_id == ^int_id)

          _ ->
            q
        end

      {"search_inserted_by", val}, q when is_binary(val) and val != "" ->
        q
        |> maybe_join_inserted_by_user()
        |> where([..., inserted_by_user: u], ilike(u.email, ^"%#{val}%"))

      {"search_updated_by", val}, q when is_binary(val) and val != "" ->
        q
        |> maybe_join_updated_by_user()
        |> where([..., updated_by_user: u], ilike(u.email, ^"%#{val}%"))

      _, q ->
        q
    end)
  end

  # Helper functions to avoid duplicate joins
  defp maybe_join_inserted_by_user(query) do
    if has_named_binding?(query, :inserted_by_user) do
      query
    else
      join(query, :left, [p: p], u in assoc(p, :inserted_by), as: :inserted_by_user)
    end
  end

  defp maybe_join_updated_by_user(query) do
    if has_named_binding?(query, :updated_by_user) do
      query
    else
      join(query, :left, [p: p], u in assoc(p, :updated_by), as: :updated_by_user)
    end
  end

  defp order_by_field(query, :first_name, direction),
    do: order_by(query, [u: u], [{^direction, u.first_name}])

  defp order_by_field(query, :last_name, direction),
    do: order_by(query, [u: u], [{^direction, u.last_name}])

  defp order_by_field(query, :pid, direction), do: order_by(query, [p: p], [{^direction, p.pid}])

  defp order_by_field(query, :birth_date, direction),
    do: order_by(query, [p: p], [{^direction, p.birth_date}])

  defp order_by_field(query, :gender, direction),
    do: order_by(query, [p: p], [{^direction, p.gender}])

  defp order_by_field(query, :ci_series, direction),
    do: order_by(query, [p: p], [{^direction, p.ci_series}])

  defp order_by_field(query, :ci_number, direction),
    do: order_by(query, [p: p], [{^direction, p.ci_number}])

  defp order_by_field(query, :insurance_house, direction),
    do: order_by(query, [ih: ih], [{^direction, ih.name}])

  defp order_by_field(query, :city, direction),
    do: order_by(query, [c: c], [{^direction, c.name}])

  defp order_by_field(query, :county, direction),
    do: order_by(query, [co: co], [{^direction, co.name}])

  defp order_by_field(query, :address, direction),
    do: order_by(query, [p: p], [{^direction, p.address}])

  defp order_by_field(query, :phone, direction),
    do: order_by(query, [p: p], [{^direction, p.phone}])

  defp order_by_field(query, :inserted_by, direction) do
    query
    |> maybe_join_inserted_by_user()
    |> order_by([p: p, inserted_by_user: u], [{^direction, u.email}])
  end

  defp order_by_field(query, :updated_by, direction) do
    query
    |> maybe_join_updated_by_user()
    |> order_by([p: p, updated_by_user: u], [{^direction, u.email}])
  end

  defp order_by_field(query, _other, direction),
    do: order_by(query, [u: u], [{^direction, u.last_name}])

  @doc """
  Gets a single patient.
  """
  def get_patient(id), do: Repo.get(Patient, id)
  def get_patient!(id), do: Repo.get!(Patient, id)

  def get_patient_with_user(id) do
    Patient
    |> Repo.get(id)
    |> then(fn
      nil -> nil
      patient -> Repo.preload(patient, :user)
    end)
  end

  def get_patient_with_user!(id) do
    Patient
    |> Repo.get!(id)
    |> Repo.preload(:user)
  end

  @doc """
  Creates a patient.
  """
  def create_patient(attrs \\ %{}) do
    %Patient{}
    |> Patient.changeset(attrs)
    |> Repo.insert()
  end

  @doc """
  Updates a patient.
  """
  def update_patient(%Patient{} = patient, attrs, current_user_id) do
    patient
    |> Patient.changeset(
      Map.merge(attrs, %{
        "updated_by_id" => current_user_id
      })
    )
    |> Repo.update()
  end

  @doc """
  Deletes a patient.
  """
  def delete_patient(%Patient{} = patient) do
    Repo.delete(patient)
  end

  @doc """
  Returns an `%Ecto.Changeset{}` for tracking patient changes.
  """
  def change_patient(%Patient{} = patient, attrs \\ %{}) do
    Patient.changeset(patient, attrs)
  end

  @doc """
  Updates a patient and their associated user record in a single transaction.
  """
  def update_patient_with_user(%Patient{user: user} = patient, attrs, current_user) do
    user_attrs =
      Map.take(attrs, ["email", "first_name", "last_name"])

    patient_attrs =
      attrs
      |> Map.drop(["pid", "cid", "email", "first_name", "last_name"])
      |> Map.put("updated_by_id", current_user.id)
      |> Enum.reject(fn {_k, v} -> v in [nil, ""] end)
      |> Map.new()

    multi =
      Ecto.Multi.new()
      |> Ecto.Multi.update(:user, User.profile_changeset(user, user_attrs, current_user.id))
      |> Ecto.Multi.update(:patient, Patient.changeset(patient, patient_attrs))

    case Repo.transaction(multi) do
      {:ok, %{patient: updated_patient}} ->
        {:ok, updated_patient}

      {:error, _step, failed_changeset, _changes} ->
        {:error, failed_changeset}
    end
  end

  @doc """
  Creates a new User and an associated Patient in a single transaction.
  It also orchestrates sending the confirmation email on success.
  """
  def create_user_and_patient(attrs, current_user, url_function) do
    user_params =
      %{
        "email" => attrs["email"],
        "password" => "Password123!",
        "first_name" => attrs["first_name"],
        "last_name" => attrs["last_name"]
      }
      |> Map.put("role", Constants.get_user_role_default_value())
      |> Map.put("status", Constants.get_user_registration_default_status())
      |> Map.put("inserted_by_id", current_user.id)
      |> Map.put("updated_by_id", current_user.id)

    multi =
      Ecto.Multi.new()
      |> Ecto.Multi.insert(:user, User.registration_changeset(%User{}, user_params))
      |> Ecto.Multi.insert(:patient, fn %{user: user} ->
        patient_params =
          attrs
          |> enrich_patient_params_from_pid()
          |> Map.put("user_id", user.id)
          |> Map.put("inserted_by_id", current_user.id)
          |> Map.put("updated_by_id", current_user.id)

        Patient.changeset(%Patient{}, patient_params)
      end)

    case Repo.transaction(multi) do
      {:ok, %{user: user, patient: patient}} ->
        Accounts.deliver_user_confirmation_instructions(user, url_function)
        {:ok, patient}

      {:error, _step, failed_changeset, _changes} ->
        {:error, failed_changeset}
    end
  end

  def enrich_patient_params_from_pid(params) do
    params
    |> Map.put("gender", UserUtils.extract_gender_from_pid(params["pid"] || ""))
    |> Map.put("cid", to_string(UserUtils.calculate_cid(params["pid"] || "")))
    |> case do
      p ->
        case UserUtils.extract_birth_date_from_pid(p["pid"] || "") do
          {:ok, date} -> Map.put(p, "birth_date", Date.to_iso8601(date))
          :error -> p
        end
    end
  end

  @doc """
  Returns a list of patients formatted for select dropdowns.
  """
  def list_patients_for_select do
    list_patients()
    |> Enum.map(fn patient ->
      {"#{patient.user.first_name} #{patient.user.last_name}", patient.id}
    end)
  end
end
