defmodule HospitalManager.Repo.Migrations.CreateMedicationLogs do
  use Ecto.Migration

  def change do
    create table(:medication_logs) do
      add :number, :string
      add :type, :string, default: "Standard"
      add :status, :string, default: "Draft"
      add :hospitalisation_id, references(:hospitalisations, on_delete: :delete_all)
      add :doctor_id, references(:doctors, on_delete: :nothing)
      add :inserted_by_id, references(:users, on_delete: :nothing)
      add :updated_by_id, references(:users, on_delete: :nothing)

      timestamps(type: :utc_datetime_usec)
    end

    create unique_index(:medication_logs, [:number])

    create table(:medication_log_items) do
      add :requested_quantity, :integer, default: 1
      add :issued_quantity, :integer
      add :notes, :string
      add :medication_log_id, references(:medication_logs, on_delete: :delete_all)
      add :pharmacy_item_id, references(:pharmacy_items, on_delete: :nothing)
      add :inserted_by_id, references(:users, on_delete: :nothing)
      add :updated_by_id, references(:users, on_delete: :nothing)

      timestamps(type: :utc_datetime_usec)
    end
  end
end
