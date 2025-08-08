defmodule HospitalManager.Hospitalisations.Hospitalisation do
  @moduledoc """
  Schema for a patient hospitalisation record.
  """
  use Ecto.Schema
  import Ecto.Changeset

  alias HospitalManager.Accounts.User
  alias HospitalManager.Doctors.Doctor
  alias HospitalManager.Patients.Patient
  alias HospitalManager.Utils.Auditable

  @type_enums [:day, :continuous]

  @primary_key {:id, :id, autogenerate: true}
  schema "hospitalisations" do
    field :number, :string
    field :type, Ecto.Enum, values: @type_enums
    field :admission_date, :date

    belongs_to :department, HospitalManager.Departments.Department,
      foreign_key: :department_id,
      type: :id

    belongs_to :patient, Patient, foreign_key: :patient_id, type: :id
    belongs_to :doctor, Doctor, foreign_key: :doctor_id, type: :id

    has_many :medication_logs, HospitalManager.MedicationLogs.MedicationLog
    has_many :hospitalisation_diagnoses, HospitalManager.Hospitalisations.HospitalisationDiagnosis

    use Auditable, user_module: User

    timestamps()
  end

  @doc false
  def changeset(hospitalisation, attrs, current_user \\ nil) do
    hospitalisation
    |> cast(attrs, [
      :number,
      :type,
      :admission_date,
      :department_id,
      :patient_id,
      :doctor_id
    ])
    |> validate_required([
      :number,
      :type,
      :admission_date,
      :patient_id,
      :doctor_id,
      :department_id
    ])
    |> unique_constraint(:number, name: :hospitalisations_number_index)
    |> Auditable.maybe_put_audit_fields(current_user)
  end

  @doc """
  Applies changes from patient/doctor selection without running full validations.
  This prevents "can't be blank" errors from appearing prematurely.
  """
  def apply_selection_changes(changeset, attrs) do
    changeset
    |> cast(attrs, [:patient_id, :doctor_id])
  end
end
