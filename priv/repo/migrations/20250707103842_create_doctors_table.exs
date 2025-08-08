defmodule HospitalManager.Repo.Migrations.CreateDoctorsTable do
  use Ecto.Migration

  def change do
    create table(:doctors) do
      add :medical_doctor_id, references(:medical_doctors, on_delete: :nothing, type: :id),
        null: false

      add :speciality_id, references(:specialities, on_delete: :nothing, type: :id), null: true
      add :deleted_at, :utc_datetime, null: true
      add :inserted_by_id, references(:users, on_delete: :nothing, type: :id), null: true
      add :updated_by_id, references(:users, on_delete: :nothing, type: :id), null: true

      timestamps(type: :utc_datetime)
    end

    create index(:doctors, [:medical_doctor_id])
    create index(:doctors, [:speciality_id])
  end
end
