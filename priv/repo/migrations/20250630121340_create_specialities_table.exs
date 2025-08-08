defmodule HospitalManager.Repo.Migrations.CreateSpecialitiesTable do
  use Ecto.Migration

  def change do
    create table(:specialities) do
      add :code, :string, null: false
      add :name, :string, null: false
      add :valid_from, :date, null: false
      add :inserted_by_id, references(:users, on_delete: :nothing, type: :id), null: true
      add :updated_by_id, references(:users, on_delete: :nothing, type: :id), null: true

      timestamps(type: :utc_datetime)
    end

    create unique_index(:specialities, [:code])
  end
end
