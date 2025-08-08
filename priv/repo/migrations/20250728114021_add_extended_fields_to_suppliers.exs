defmodule HospitalManager.Repo.Migrations.AddExtendedFieldsToSuppliers do
  use Ecto.Migration

  def change do
    alter table(:suppliers) do
      # Legal and administrative data
      add :registration_number, :string
      add :status, :string
      add :registration_date, :date

      # Address information
      add :address, :text
      add :county, :string
      add :locality, :string
      add :street, :string
      add :postal_code, :string

      # Contact information
      add :phone, :string
      add :email, :string
      add :website, :string

      # VAT information
      add :vat_registered, :boolean, default: false
      add :vat_number, :string

      # Business activity
      add :caen_code, :string
      add :caen_description, :text

      # API metadata
      add :api_source, :string
      add :api_last_sync, :utc_datetime
    end

    # Only essential indexes for search performance
    create index(:suppliers, [:county])
    create index(:suppliers, [:locality])
    create index(:suppliers, [:email])
    create index(:suppliers, [:api_source])
  end
end
