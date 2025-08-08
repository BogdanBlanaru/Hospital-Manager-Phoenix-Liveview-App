defmodule HospitalManager.Repo.Migrations.CreateInsuranceHouses do
  use Ecto.Migration

  def change do
    create table(:insurance_houses) do
      add :name, :string, null: false

      timestamps()
    end

    create unique_index(:insurance_houses, [:name])
  end
end
