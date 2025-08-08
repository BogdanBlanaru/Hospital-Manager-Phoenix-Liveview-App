defmodule HospitalManager.Repo.Migrations.CreateDiagnosesTable do
  use Ecto.Migration

  def change do
    create table(:diagnoses) do
      add :code, :string, null: false
      add :name, :string, null: false
      add :entity_level, :integer
      add :parent_code, :string

      add :inserted_by_id, references(:users, on_delete: :nothing, type: :id), null: true
      add :updated_by_id, references(:users, on_delete: :nothing, type: :id), null: true

      timestamps(type: :utc_datetime)
    end

    create unique_index(:diagnoses, [:code])
  end
end
