defmodule HospitalManager.Repo.Migrations.CreateLaboratoryServices do
  use Ecto.Migration

  def change do
    create table(:laboratory_services) do
      add :code, :string, null: false
      add :name, :string, null: false
      add :is_high_level, :boolean, default: false, null: false
      add :is_rec_by_pc, :boolean, default: false, null: false
      add :has_formula, :boolean, default: false, null: false
      add :is_in_clinic, :boolean, default: false, null: false
      add :valid_from, :date, null: false
      add :valid_to, :date
      add :service_type, :integer, null: false

      add :inserted_by_id, references(:users, type: :id, on_delete: :nothing)
      add :updated_by_id, references(:users, type: :id, on_delete: :nothing)

      timestamps(type: :utc_datetime)
    end

    create unique_index(:laboratory_services, [:code])
  end
end
