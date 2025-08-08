defmodule HospitalManager.Doctors.Doctor do
  @moduledoc """
  Schema for employed doctors in the hospital.

  Represents a doctor that is actively employed by the hospital.
  Links medical doctors from the nomenclature with their assigned specialities
  and provides auditing capabilities including soft delete functionality.
  """
  use Ecto.Schema
  import Ecto.Changeset

  alias HospitalManager.Utils.Auditable

  schema "doctors" do
    belongs_to :medical_doctor, HospitalManager.Nomenclature.MedicalDoctor,
      foreign_key: :medical_doctor_id

    belongs_to :speciality, HospitalManager.Nomenclature.Speciality, foreign_key: :speciality_id
    field :deleted_at, :utc_datetime

    use HospitalManager.Utils.Auditable, user_module: HospitalManager.Accounts.User

    timestamps(type: :utc_datetime)
  end

  @doc false
  def changeset(doctor, attrs, current_user \\ nil) do
    doctor
    |> cast(attrs, [
      :medical_doctor_id,
      :speciality_id,
      :deleted_at,
      :inserted_by_id,
      :updated_by_id
    ])
    |> validate_required([:medical_doctor_id])
    |> assoc_constraint(:medical_doctor)
    |> assoc_constraint(:speciality)
    |> assoc_constraint(:inserted_by)
    |> assoc_constraint(:updated_by)
    |> Auditable.maybe_put_audit_fields(current_user)
  end
end
