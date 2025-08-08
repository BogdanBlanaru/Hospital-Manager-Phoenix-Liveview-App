defmodule HospitalManager.Repo.Migrations.CreateSequencesTable do
  use Ecto.Migration

  def change do
    create table(:sequences) do
      add :doc_type, :string, null: false
      add :prefix, :string, default: ""
      add :initial_value, :integer, default: 1
      add :increment, :integer, default: 1
      add :num_length, :integer
      add :current_value, :integer

      add :inserted_by_id, references(:users, on_delete: :nothing, type: :id), null: true
      add :updated_by_id, references(:users, on_delete: :nothing, type: :id), null: true
      add :deleted_at, :utc_datetime, null: true

      timestamps(type: :utc_datetime)
    end

    create unique_index(:sequences, [:doc_type])
  end
end
