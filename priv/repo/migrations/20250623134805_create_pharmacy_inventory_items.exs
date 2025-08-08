defmodule HospitalManager.Repo.Migrations.CreatePharmacyItems do
  use Ecto.Migration

  def change do
    create table(:pharmacy_items) do
      add :drug_code, :string, null: false
      add :drug_name, :string, null: false
      add :drug_concentration, :string
      add :quantity, :integer, null: false, default: 0
      add :unit_price, :decimal, precision: 15, scale: 2
      add :lot_number, :string
      add :store, :string
      add :unit_of_measure, :string
      add :expiration_date, :date

      add :inserted_by_id, references(:users, on_delete: :nothing, type: :id)
      add :updated_by_id, references(:users, on_delete: :nothing, type: :id)

      timestamps(type: :utc_datetime_usec)
    end
  end
end
