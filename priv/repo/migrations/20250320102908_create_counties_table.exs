defmodule HospitalManager.Repo.Migrations.CreateCountiesTable do
  use Ecto.Migration

  def change do
    create table(:counties) do
      add :code, :integer, null: false
      add :name, :string, null: false
      add :abbreviation, :string, null: false
      add :zone, :integer, null: false

      timestamps(type: :utc_datetime)
    end

    create unique_index(:counties, [:code])
  end
end
