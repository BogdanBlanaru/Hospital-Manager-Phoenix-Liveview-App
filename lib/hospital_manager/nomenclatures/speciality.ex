defmodule HospitalManager.Nomenclature.Speciality do
  @moduledoc """
  Ecto schema for the Specialities table.
  """

  use Ecto.Schema
  import Ecto.Changeset
  alias HospitalManager.Utils.Auditable

  schema "specialities" do
    field :code, :string
    field :name, :string
    field :valid_from, :date

    use HospitalManager.Utils.Auditable, user_module: HospitalManager.Accounts.User

    timestamps(type: :utc_datetime)
  end

  @required_fields ~w(code name valid_from)a

  @doc false
  def changeset(speciality, attrs, current_user \\ nil) do
    speciality
    |> cast(attrs, @required_fields)
    |> validate_required(@required_fields)
    |> unique_constraint(:code)
    |> Auditable.maybe_put_audit_fields(current_user)
  end
end
