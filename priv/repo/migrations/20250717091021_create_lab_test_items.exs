defmodule HospitalManager.Repo.Migrations.CreateLabTestItems do
  use Ecto.Migration

  def change do
    create table(:lab_test_items) do
      add :price, :decimal, precision: 10, scale: 2, null: false
      add :result, :text
      add :reference_values, :text
      add :notes, :text

      add :lab_test_id, references(:lab_tests, on_delete: :delete_all), null: false

      add :laboratory_service_id, references(:laboratory_services, on_delete: :restrict),
        null: false

      # Audit fields
      add :inserted_by_id, references(:users, on_delete: :nilify_all)
      add :updated_by_id, references(:users, on_delete: :nilify_all)

      timestamps(type: :utc_datetime_usec)
    end

    create index(:lab_test_items, [:lab_test_id])
    create index(:lab_test_items, [:laboratory_service_id])
    create index(:lab_test_items, [:inserted_at])
  end
end
