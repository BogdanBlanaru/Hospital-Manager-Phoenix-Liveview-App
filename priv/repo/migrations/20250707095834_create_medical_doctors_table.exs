defmodule HospitalManager.Repo.Migrations.CreateMedicalDoctorsTable do
  use Ecto.Migration

  def change do
    create table(:medical_doctors) do
      add :full_name, :string, null: false
      add :stencil, :string, null: false
      add :valid_from, :date

      add :inserted_by_id, references(:users, on_delete: :nothing, type: :id), null: true
      add :updated_by_id, references(:users, on_delete: :nothing, type: :id), null: true

      timestamps(type: :utc_datetime)
    end

    create unique_index(:medical_doctors, [:stencil])
  end
end
