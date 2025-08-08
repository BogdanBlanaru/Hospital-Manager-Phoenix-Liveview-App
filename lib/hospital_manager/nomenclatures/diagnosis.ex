defmodule HospitalManager.Nomenclatures.Diagnosis do
  @moduledoc """
  Defines the Ecto schema for diagnoses, including fields, types,
  and changesets for data validation and transformation.
  """
  use Ecto.Schema
  import Ecto.Changeset
  alias HospitalManager.Utils.Auditable

  schema "diagnoses" do
    field :code, :string
    field :name, :string
    field :entity_level, :integer
    field :parent_code, :string

    use HospitalManager.Utils.Auditable, user_module: HospitalManager.Accounts.User

    timestamps(type: :utc_datetime)
  end

  @required_fields [:code, :name]
  @optional_fields [:entity_level, :parent_code]
  @all_fields @required_fields ++ @optional_fields

  @doc """
  Creates a changeset for a diagnosis record.
  """
  def changeset(diagnosis, attrs, current_user \\ nil) do
    diagnosis
    |> cast(attrs, @all_fields)
    |> validate_required(@required_fields)
    |> unique_constraint(:code)
    |> Auditable.maybe_put_audit_fields(current_user)
  end
end
