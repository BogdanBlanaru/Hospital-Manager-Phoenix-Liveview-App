defmodule HospitalManager.Contracts.ContractLaboratoryService do
  @moduledoc """
  Join schema for linking Contracts and LaboratoryServices with a price and soft‑delete/audit support.
  """
  use Ecto.Schema
  use Gettext, backend: HospitalManagerWeb.Gettext

  import Ecto.Changeset

  alias HospitalManager.Contracts.Contract
  alias HospitalManager.Nomenclatures.LaboratoryService
  alias HospitalManager.Utils.Auditable

  schema "contracts_laboratory_services" do
    field :price, :decimal
    field :is_deleted, :boolean, default: false

    belongs_to :laboratory_service, LaboratoryService,
      foreign_key: :laboratory_service_id,
      type: :id

    belongs_to :contract, Contract, foreign_key: :contract_id, type: :id

    use Auditable, user_module: HospitalManager.Accounts.User

    timestamps(type: :utc_datetime)
  end

  @doc false
  def changeset(record, attrs, current_user \\ nil) do
    record
    |> cast(attrs, [
      :price,
      :is_deleted,
      :laboratory_service_id,
      :contract_id
    ])
    |> validate_required([:price, :laboratory_service_id, :contract_id])
    |> foreign_key_constraint(:laboratory_service_id)
    |> foreign_key_constraint(:contract_id)
    |> unique_constraint(
      [:laboratory_service_id, :contract_id],
      name: :unique_laboratory_service_per_contract,
      message: gettext("This laboratory service is already assigned to the contract")
    )
    |> Auditable.maybe_put_audit_fields(current_user)
  end
end
