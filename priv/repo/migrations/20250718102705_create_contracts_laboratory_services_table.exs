defmodule HospitalManager.Repo.Migrations.CreateContractsLaboratoryServicesTable do
  use Ecto.Migration

  def change do
    create table(:contracts_laboratory_services) do
      add :price, :decimal, precision: 10, scale: 2, null: false
      add :is_deleted, :boolean, default: false, null: false

      add :laboratory_service_id,
          references(:laboratory_services, on_delete: :nothing, type: :id),
          null: false

      add :contract_id, references(:contracts, on_delete: :nothing, type: :id), null: false

      add :inserted_by_id, references(:users, on_delete: :nothing, type: :id), null: true
      add :updated_by_id, references(:users, on_delete: :nothing, type: :id), null: true

      timestamps(type: :utc_datetime)
    end
  end
end
