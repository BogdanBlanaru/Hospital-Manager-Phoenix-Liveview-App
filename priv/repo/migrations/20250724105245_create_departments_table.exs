defmodule HospitalManager.Repo.Migrations.CreateDepartmentsTable do
  use Ecto.Migration

  def change do
    create table(:departments) do
      add :name, :string, null: false

      add :inserted_by_id, references(:users, type: :id, on_delete: :nothing)
      add :updated_by_id, references(:users, type: :id, on_delete: :nothing)

      timestamps(type: :utc_datetime)
    end

    create unique_index(:departments, [:name])
  end
end
