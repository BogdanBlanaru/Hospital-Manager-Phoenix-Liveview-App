defmodule HospitalManager.Departments.Department do
  @moduledoc """
  Ecto schema and changeset for hospital departments.
  """
  use Ecto.Schema
  import Ecto.Changeset

  alias HospitalManager.Utils.Auditable

  schema "departments" do
    field :name, :string

    use HospitalManager.Utils.Auditable, user_module: HospitalManager.Accounts.User

    timestamps(type: :utc_datetime)
  end

  @doc false
  def changeset(department, attrs, current_user \\ nil) do
    department
    |> cast(attrs, [:name])
    |> validate_required([:name])
    |> unique_constraint(:name)
    |> Auditable.maybe_put_audit_fields(current_user)
  end
end
