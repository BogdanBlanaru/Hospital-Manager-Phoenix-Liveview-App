defmodule HospitalManager.MedicationLogs.MedicationLogItem do
  @moduledoc "Schema for an item within a medication log."
  use Ecto.Schema
  import Ecto.Changeset
  alias HospitalManager.Accounts.User
  alias HospitalManager.MedicationLogs.MedicationLog
  alias HospitalManager.Pharmacy.InventoryItem
  alias HospitalManager.Utils.Auditable

  schema "medication_log_items" do
    field :requested_quantity, :integer, default: 1
    field :issued_quantity, :integer
    field :notes, :string

    belongs_to :medication_log, MedicationLog
    belongs_to :pharmacy_item, InventoryItem

    use Auditable, user_module: User

    timestamps(type: :utc_datetime_usec)
  end

  @doc false
  def changeset(item, attrs, current_user) do
    item
    |> cast(attrs, [
      :requested_quantity,
      :issued_quantity,
      :notes,
      :medication_log_id,
      :pharmacy_item_id
    ])
    |> validate_required([:requested_quantity, :medication_log_id, :pharmacy_item_id])
    |> validate_number(:requested_quantity, greater_than: 0)
    |> foreign_key_constraint(:medication_log_id)
    |> foreign_key_constraint(:pharmacy_item_id)
    |> Auditable.maybe_put_audit_fields(current_user)
  end
end
