defmodule HospitalManager.MedicationLogs.MedicationLog do
  @moduledoc "Schema for a medication log (Condica)."
  use Ecto.Schema
  import Ecto.Changeset

  alias HospitalManager.Accounts.User
  alias HospitalManager.Doctors.Doctor
  alias HospitalManager.Hospitalisations.Hospitalisation
  alias HospitalManager.MedicationLogs.MedicationLogItem
  alias HospitalManager.Utils.Auditable

  @types ["Standard", "Emergency", "Discharge"]
  def types, do: @types

  @statuses ["Draft", "Issued", "Completed", "Cancelled"]
  def statuses, do: @statuses

  schema "medication_logs" do
    field :number, :string
    field :type, :string, default: "Standard"
    field :status, :string, default: "Draft"

    belongs_to :hospitalisation, Hospitalisation
    belongs_to :doctor, Doctor
    has_many :items, MedicationLogItem, preload_order: [asc: :id]

    use Auditable, user_module: User

    timestamps(type: :utc_datetime_usec)
  end

  @doc false
  def changeset(log, attrs, current_user) do
    log
    |> cast(attrs, [
      :type,
      :status,
      :hospitalisation_id,
      :doctor_id
    ])
    |> validate_required([:type, :status, :hospitalisation_id, :doctor_id])
    |> validate_inclusion(:type, types())
    |> validate_inclusion(:status, statuses())
    |> generate_number()
    |> Auditable.maybe_put_audit_fields(current_user)
  end

  defp generate_number(changeset) do
    case get_field(changeset, :number) do
      nil ->
        put_change(changeset, :number, "CON-#{:os.system_time(:millisecond)}")

      _ ->
        changeset
    end
  end
end
