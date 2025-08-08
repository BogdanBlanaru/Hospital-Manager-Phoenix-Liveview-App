defmodule HospitalManager.Nomenclatures.LaboratoryService do
  @moduledoc """
  Represents the Ecto schema for a `LaboratoryService`.

  This module defines the data structure and validations for laboratory services
  available in the hospital's nomenclature. It includes the schema definition,
  fields, and a `changeset` function to ensure data integrity. Auditing fields
  are automatically included to track record creation and updates.
  """

  use Ecto.Schema
  import Ecto.Changeset
  alias HospitalManager.Utils.Auditable

  @required_fields [:code, :name, :valid_from]
  @optional_fields [
    :is_high_level,
    :is_rec_by_pc,
    :has_formula,
    :is_in_clinic,
    :valid_to,
    :service_type
  ]
  @all_fields @required_fields ++ @optional_fields

  schema "laboratory_services" do
    field :code, :string
    field :name, :string
    field :is_high_level, :boolean, default: false
    field :is_rec_by_pc, :boolean, default: false
    field :has_formula, :boolean, default: false
    field :is_in_clinic, :boolean, default: false
    field :valid_from, :date
    field :valid_to, :date
    field :service_type, :integer

    use HospitalManager.Utils.Auditable, user_module: HospitalManager.Accounts.User
    timestamps(type: :utc_datetime)
  end

  @doc "Creates a changeset for a laboratory service, applying validations and audit fields."
  def changeset(service, attrs, current_user \\ nil) do
    service
    |> cast(attrs, @all_fields)
    |> validate_required(@required_fields)
    |> unique_constraint(:code)
    |> Auditable.maybe_put_audit_fields(current_user)
  end
end
