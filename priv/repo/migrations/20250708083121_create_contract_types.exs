defmodule HospitalManager.Repo.Migrations.CreateContractTypes do
  use Ecto.Migration

  def change do
    create table(:contract_types) do
      add :code, :string, null: false
      add :name, :string, null: false
      add :description, :text
      add :inserted_by_id, references(:users, on_delete: :nothing, type: :id), null: true
      add :updated_by_id, references(:users, on_delete: :nothing, type: :id), null: true
      add :is_deleted, :boolean, default: false, null: false
      timestamps(type: :utc_datetime)
    end

    create unique_index(:contract_types, [:code])
    create unique_index(:contract_types, [:name])
  end
end
