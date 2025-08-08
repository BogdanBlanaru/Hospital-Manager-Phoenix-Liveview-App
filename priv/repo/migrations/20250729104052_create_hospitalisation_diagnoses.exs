defmodule HospitalManager.Repo.Migrations.CreateHospitalisationDiagnoses do
  use Ecto.Migration

  def change do
    create table(:hospitalisation_diagnoses) do
      add :diagnosis_type, :string, null: false
      add :custom_code, :string
      add :custom_name, :text
      add :notes, :text

      add :hospitalisation_id, references(:hospitalisations, on_delete: :delete_all), null: false
      add :diagnosis_id, references(:diagnoses, on_delete: :delete_all)

      add :inserted_by_id, references(:users, on_delete: :nilify_all)
      add :updated_by_id, references(:users, on_delete: :nilify_all)

      timestamps(type: :utc_datetime)
    end

    # Ensure unique diagnosis type per hospitalisation (for specific types)
    create unique_index(
             :hospitalisation_diagnoses,
             [:hospitalisation_id, :diagnosis_type, :diagnosis_id],
             name: :unique_hospitalisation_diagnosis_type,
             where:
               "diagnosis_type IN ('internal', 'principal', 'principal_2', 'discharge', '72_hour')"
           )
  end
end
