defmodule HospitalManager.Repo.Migrations.AddAuditFieldsToDrugs do
  use Ecto.Migration

  def change do
    alter table(:drugs) do
      add :inserted_by_id, references(:users, on_delete: :nothing, type: :id), null: true
      add :updated_by_id, references(:users, on_delete: :nothing, type: :id), null: true
    end
  end
end
