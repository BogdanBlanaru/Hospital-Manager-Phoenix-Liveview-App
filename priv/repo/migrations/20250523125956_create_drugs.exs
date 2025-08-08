defmodule HospitalManager.Repo.Migrations.CreateDrugs do
  use Ecto.Migration

  def change do
    create table(:drugs) do
      add :code, :string, null: false
      add :name, :string, null: false
      add :active_substance, :string
      add :concentration, :string
      add :pharmaceutical_form, :string
      add :presentation_mode, :text
      add :company, :string
      add :country, :string
      add :atc_code, :string
      add :is_narcotic, :boolean, default: false, null: false
      add :is_fractional, :boolean, default: false, null: false
      add :is_special, :boolean, default: false, null: false
      add :is_brand, :boolean, default: false, null: false
      add :has_bio_equiv, :boolean, default: false, null: false
      add :qty_per_package, :integer
      add :price_per_package, :decimal, precision: 12, scale: 4
      add :wholesale_price_per_package, :decimal, precision: 12, scale: 4
      add :prescription_mode, :string
      add :valid_from, :date

      add :last_imported_at, :utc_datetime_usec

      timestamps(updated_at: false, type: :utc_datetime_usec)
    end

    create unique_index(:drugs, [:code])
    create index(:drugs, [:name])
    create index(:drugs, [:active_substance])
    create index(:drugs, [:atc_code])
  end
end
