defmodule HospitalManager.Repo.Migrations.AddAuditFieldsToCounties do
  use Ecto.Migration

  def change do
    alter table(:counties) do
      add :inserted_by_id, references(:users, on_delete: :nothing, type: :id), null: true
      add :updated_by_id, references(:users, on_delete: :nothing, type: :id), null: true
    end
  end
end
