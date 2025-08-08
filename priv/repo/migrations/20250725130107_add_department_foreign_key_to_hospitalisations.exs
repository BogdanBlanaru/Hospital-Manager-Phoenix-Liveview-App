defmodule HospitalManager.Repo.Migrations.AddDepartmentForeignKeyToHospitalisations do
  use Ecto.Migration

  def up do
    alter table(:hospitalisations) do
      add :department_id, references(:departments, on_delete: :nothing, type: :id), null: true
    end

    create index(:hospitalisations, [:department_id])

    alter table(:hospitalisations) do
      remove :department
    end
  end

  def down do
    alter table(:hospitalisations) do
      add :department, :string, null: true
    end

    execute("""
    UPDATE hospitalisations
    SET department = departments.name
    FROM departments
    INNER JOIN hospitalisations AS h ON h.department_id = departments.id
    WHERE hospitalisations.id = h.id
    """)

    drop index(:hospitalisations, [:department_id])

    alter table(:hospitalisations) do
      remove :department_id
    end
  end
end
