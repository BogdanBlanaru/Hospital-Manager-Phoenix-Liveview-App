defmodule HospitalManager.Repo.Migrations.CreatePatients do
  use Ecto.Migration

  def change do
    create table(:patients) do
      add :pid, :string, null: false
      add :gender, :string
      add :birth_date, :date, null: false
      add :address, :string
      add :phone, :string
      add :ci_series, :string
      add :ci_number, :string
      add :cid, :string, null: false
      add :inserted_by_id, references(:users, on_delete: :nothing, type: :id), null: true
      add :updated_by_id, references(:users, on_delete: :nothing, type: :id), null: true
      add :county_id, references(:counties, on_delete: :nilify_all)
      add :city_id, references(:cities, on_delete: :nilify_all)

      add :user_id, references(:users, on_delete: :delete_all), null: false
      add :insurance_house_id, references(:insurance_houses, on_delete: :nilify_all), null: true
      timestamps(type: :utc_datetime)
    end

    create index(:patients, [:pid])

    create unique_index(
             :patients,
             [:pid, :ci_series, :ci_number],
             name: :patients_pid_ci_series_ci_number_index
           )

    create index(:patients, [:user_id])
  end
end
