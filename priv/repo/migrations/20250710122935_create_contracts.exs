defmodule HospitalManager.Repo.Migrations.CreateContracts do
  use Ecto.Migration

  def change do
    create table(:contracts) do
      add :number, :string, null: false
      add :start_date, :date, null: false
      add :end_date, :date, null: false
      add :is_default, :boolean, default: false, null: false
      add :is_deleted, :boolean, default: false, null: false

      add :contract_type_id, references(:contract_types, on_delete: :nothing, type: :id),
        null: false

      add :supplier_id, references(:suppliers, on_delete: :nothing, type: :id), null: false

      add :inserted_by_id, references(:users, on_delete: :nothing, type: :id), null: true
      add :updated_by_id, references(:users, on_delete: :nothing, type: :id), null: true

      timestamps(type: :utc_datetime)
    end
  end
end
