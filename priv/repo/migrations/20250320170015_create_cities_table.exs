defmodule HospitalManager.Repo.Migrations.CreateCitiesTable do
  use Ecto.Migration

  def change do
    create table(:cities) do
      add :code, :integer, null: false
      add :name, :string, null: false
      add :postal_code, :integer
      add :county_id, references(:counties, on_delete: :nothing)
      add :parent_id, references(:cities, on_delete: :nothing)
      add :category, :integer, null: false
      add :region, :integer, null: false

      timestamps(type: :utc_datetime)
    end

    create unique_index(:cities, [:code])
  end
end
