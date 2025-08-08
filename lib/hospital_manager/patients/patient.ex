defmodule HospitalManager.Patients.Patient do
  use Ecto.Schema
  import Ecto.Changeset
  import HospitalManager.CommonValidators
  use Gettext, backend: HospitalManagerWeb.Gettext

  @moduledoc """
  Represents the schema for a patient, with fields PID, birth date, address, etc.
  """

  # Added :insurance_house_id to the list of required fields
  @required_fields ~w(pid birth_date user_id insurance_house_id county_id city_id)a
  @optional_fields ~w(address phone gender ci_series ci_number cid)a

  schema "patients" do
    field :pid, :string
    field :birth_date, :date
    field :address, :string
    field :phone, :string
    field :gender, :string
    field :ci_series, :string
    field :ci_number, :string
    field :cid, :string

    belongs_to :user, HospitalManager.Accounts.User
    belongs_to :insurance_house, HospitalManager.InsuranceHouse
    belongs_to :county, HospitalManager.Addresses.County
    belongs_to :city, HospitalManager.Addresses.City
    belongs_to :inserted_by, HospitalManager.Accounts.User, type: :id
    belongs_to :updated_by, HospitalManager.Accounts.User, type: :id

    timestamps(type: :utc_datetime)
  end

  @doc """
  Builds a changeset for creating or updating a patient.
  """
  def changeset(patient, attrs) do
    patient
    |> cast(attrs, @required_fields ++ @optional_fields ++ ~w(inserted_by_id updated_by_id)a)
    |> validate_required(@required_fields)
    |> validate_pid(validate_pid: true)
    |> validate_inclusion(:gender, ["M", "F"],
      message: dgettext("errors", "Gender must be M or F")
    )
    |> validate_format(:ci_series, ~r/^[A-Z]{1,2}$/,
      message: dgettext("errors", "CI Series must be 1-2 uppercase letters")
    )
    |> validate_format(:ci_number, ~r/^\d+$/,
      message: dgettext("errors", "CI Number must be numeric")
    )
    |> validate_length(:address, max: 200)
    |> unique_constraint(:pid,
      name: :patients_pid_ci_series_ci_number_index,
      message:
        dgettext("errors", "The combination of PID, CI Series and CI Number must be unique")
    )
    |> foreign_key_constraint(:insurance_house_id,
      message: dgettext("errors", "Invalid insurance house")
    )
    |> foreign_key_constraint(:county_id,
      message: dgettext("errors", "Invalid county")
    )
    |> foreign_key_constraint(:city_id,
      message: dgettext("errors", "Invalid city")
    )
  end
end
