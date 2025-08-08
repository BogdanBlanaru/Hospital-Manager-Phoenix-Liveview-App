defmodule HospitalManager.Repo.Migrations.RemoveFieldsFromUsers do
  use Ecto.Migration

  def change do
    alter table(:users) do
      remove :pid, :string
      remove :gender, :string
      remove :phone, :string
      remove :address, :string
      remove :city, :string
      remove :county, :string
      remove :postal_code, :string
    end
  end
end
