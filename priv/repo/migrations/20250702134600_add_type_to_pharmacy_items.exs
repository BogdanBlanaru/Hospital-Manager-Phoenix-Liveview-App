defmodule HospitalManager.Repo.Migrations.AddTypeToPharmacyItems do
  use Ecto.Migration

  def change do
    alter table(:pharmacy_items) do
      add :type, :string, default: "drug", null: false
    end

    execute "UPDATE pharmacy_items SET type = 'drug'"
  end
end
