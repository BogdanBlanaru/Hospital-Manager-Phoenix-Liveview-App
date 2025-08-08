defmodule HospitalManager.Contracts.Supplier do
  @moduledoc """
  Defines the Ecto schema for a `Supplier`.

  This module represents companies that provide goods or services to the hospital.
  It includes extended fields for Romanian company data retrieved from OpenAPI.ro,
  with the schema definition including fields like `name`, `tin`, contact information,
  and provides changeset functions for creating and validating supplier records.
  """

  use Ecto.Schema
  import Ecto.Changeset

  alias HospitalManager.CommonValidators
  alias HospitalManager.Utils.Auditable

  schema "suppliers" do
    field :name, :string
    field :tin, :string
    field :is_deleted, :boolean, default: false

    field :registration_number, :string
    field :address, :string
    field :county, :string
    field :locality, :string
    field :street, :string
    field :postal_code, :string
    field :phone, :string
    field :email, :string
    field :website, :string
    field :status, :string
    field :registration_date, :date
    field :vat_registered, :boolean, default: false
    field :vat_number, :string
    field :caen_code, :string
    field :caen_description, :string
    field :api_source, :string
    field :api_last_sync, :utc_datetime

    use HospitalManager.Utils.Auditable, user_module: HospitalManager.Accounts.User

    timestamps(type: :utc_datetime)
  end

  @required_fields [:name, :tin]
  @optional_fields [
    :registration_number,
    :address,
    :county,
    :locality,
    :street,
    :postal_code,
    :phone,
    :email,
    :website,
    :status,
    :registration_date,
    :vat_registered,
    :vat_number,
    :caen_code,
    :caen_description,
    :api_source,
    :api_last_sync,
    :is_deleted
  ]
  @all_fields @required_fields ++ @optional_fields

  @doc """
  Creates a changeset for a supplier record.
  """
  def changeset(supplier, attrs, current_user \\ nil) do
    supplier
    |> cast(attrs, @all_fields)
    |> validate_required(@required_fields)
    |> validate_length(:name, min: 2, max: 255)
    |> validate_length(:tin, min: 2, max: 20)
    |> CommonValidators.validate_tin(:tin)
    |> maybe_validate_email()
    |> maybe_validate_phone()
    |> maybe_validate_postal_code()
    |> validate_website_format()
    |> unique_constraint(:tin)
    |> Auditable.maybe_put_audit_fields(current_user)
  end

  @doc """
  Special changeset for importing from external APIs.
  """
  def api_import_changeset(supplier, attrs, api_source) do
    attrs_with_api_info =
      attrs
      |> Map.put("api_source", to_string(api_source))
      |> Map.put("api_last_sync", DateTime.utc_now())

    supplier
    |> cast(attrs_with_api_info, @all_fields)
    |> validate_required([:name, :tin])
    |> validate_length(:name, min: 1, max: 255)
    |> maybe_validate_email()
    |> validate_website_format()
    |> unique_constraint(:tin)
  end

  # Private validations using CommonValidators where possible
  defp maybe_validate_email(changeset) do
    case get_field(changeset, :email) do
      nil -> changeset
      "" -> changeset
      _ -> CommonValidators.validate_email_format(changeset)
    end
  end

  defp maybe_validate_phone(changeset) do
    case get_field(changeset, :phone) do
      nil -> changeset
      "" -> changeset
      _ -> CommonValidators.validate_phone(changeset)
    end
  end

  defp maybe_validate_postal_code(changeset) do
    case get_field(changeset, :postal_code) do
      nil -> changeset
      "" -> changeset
      _ -> CommonValidators.validate_postal_code(changeset)
    end
  end

  defp validate_website_format(changeset) do
    validate_format(changeset, :website, ~r/^https?:\/\/.+/,
      message: "must start with http:// or https://"
    )
  end
end
