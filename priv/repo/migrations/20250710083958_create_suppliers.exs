defmodule HospitalManager.Repo.Migrations.CreateSuppliers do
  use Ecto.Migration

  def change do
    create table(:suppliers) do
      add :name, :string, null: false
      add :tin, :string, null: false
      add :inserted_by_id, references(:users, on_delete: :nothing, type: :id), null: true
      add :updated_by_id, references(:users, on_delete: :nothing, type: :id), null: true
      add :is_deleted, :boolean, default: false, null: false

      timestamps(type: :utc_datetime)
    end

    create unique_index(:suppliers, [:tin])
  end
end
