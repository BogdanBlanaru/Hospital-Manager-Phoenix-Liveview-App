defmodule HospitalManager.Repo.Migrations.CreateHospitalisationTable do
  use Ecto.Migration

  def change do
    create table(:hospitalisations) do
      add :number, :string, null: false
      add :type, :string, null: false
      add :admission_date, :date, null: false
      add :department, :string, null: false
      add :patient_id, references(:patients, on_delete: :nothing, type: :id), null: false
      add :doctor_id, references(:doctors, on_delete: :nothing, type: :id), null: false
      add :inserted_by_id, references(:users, on_delete: :nothing, type: :id), null: true
      add :updated_by_id, references(:users, on_delete: :nothing, type: :id), null: true

      timestamps()
    end

    create unique_index(:hospitalisations, [:number])
  end
end
