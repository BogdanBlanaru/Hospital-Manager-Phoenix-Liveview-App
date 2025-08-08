defmodule HospitalManager.Contracts.ContractType do
  @moduledoc """
  Defines the Ecto schema for a `ContractType`.

  This module represents the different types of billing contracts a hospital or clinic
  might have with patients or insurance companies. It includes the schema definition
  with fields like `code` and `name`, and provides a `changeset` function for
  creating and validating contract type records, including auditable fields for tracking
  who created or last updated a record.
  """

  use Ecto.Schema
  import Ecto.Changeset
  alias HospitalManager.Utils.Auditable

  schema "contract_types" do
    field :code, :string
    field :name, :string
    field :description, :string
    field :is_deleted, :boolean, default: false

    use HospitalManager.Utils.Auditable, user_module: HospitalManager.Accounts.User

    timestamps(type: :utc_datetime)
  end

  @required_fields [:code, :name]
  @optional_fields [:description, :is_deleted]
  @all_fields @required_fields ++ @optional_fields

  @doc """
  Creates a changeset for a contract type record.
  """
  def changeset(contract_type, attrs, current_user \\ nil) do
    contract_type
    |> cast(attrs, @all_fields)
    |> validate_required(@required_fields)
    |> unique_constraint(:code)
    |> unique_constraint(:name)
    |> Auditable.maybe_put_audit_fields(current_user)
  end
end
