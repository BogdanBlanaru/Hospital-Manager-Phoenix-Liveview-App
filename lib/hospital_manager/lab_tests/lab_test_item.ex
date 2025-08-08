defmodule HospitalManager.LabTests.LabTestItem do
  @moduledoc "Schema for an item within a lab test."
  use Ecto.Schema
  import Ecto.Changeset

  alias HospitalManager.Accounts.User
  alias HospitalManager.LabTests.LabTest
  alias HospitalManager.Nomenclatures.LaboratoryService
  alias HospitalManager.Utils.Auditable

  schema "lab_test_items" do
    field :price, :decimal
    field :result, :string
    field :reference_values, :string
    field :notes, :string

    belongs_to :lab_test, LabTest
    belongs_to :laboratory_service, LaboratoryService

    use Auditable, user_module: User

    timestamps(type: :utc_datetime_usec)
  end

  @doc false
  def changeset(item, attrs, current_user) do
    item
    |> cast(attrs, [
      :price,
      :result,
      :reference_values,
      :notes,
      :lab_test_id,
      :laboratory_service_id
    ])
    |> validate_required([:price, :lab_test_id, :laboratory_service_id])
    |> validate_number(:price, greater_than_or_equal_to: 0)
    |> foreign_key_constraint(:lab_test_id)
    |> foreign_key_constraint(:laboratory_service_id)
    |> Auditable.maybe_put_audit_fields(current_user)
  end
end
