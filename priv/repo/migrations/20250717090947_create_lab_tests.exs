defmodule HospitalManager.Repo.Migrations.CreateLabTests do
  use Ecto.Migration

  def change do
    create table(:lab_tests) do
      add :number, :string, null: false
      add :status, :string, null: false, default: "Creata"
      add :contract, :string, null: false, default: "IDS"
      add :packet_name, :string
      add :total_price, :decimal, precision: 10, scale: 2, default: 0.0

      add :hospitalisation_id, references(:hospitalisations, on_delete: :delete_all), null: false
      add :doctor_id, references(:doctors, on_delete: :restrict), null: false

      # Audit fields
      add :inserted_by_id, references(:users, on_delete: :nilify_all)
      add :updated_by_id, references(:users, on_delete: :nilify_all)

      timestamps(type: :utc_datetime_usec)
    end

    create index(:lab_tests, [:hospitalisation_id])
    create index(:lab_tests, [:doctor_id])
    create index(:lab_tests, [:number])
    create index(:lab_tests, [:status])
    create index(:lab_tests, [:contract])
    create index(:lab_tests, [:inserted_at])
  end
end
