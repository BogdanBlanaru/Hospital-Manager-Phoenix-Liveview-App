defmodule HospitalManager.Addresses.County do
  @moduledoc """
  Defines a `County` struct.
  """

  use Ecto.Schema
  import Ecto.Changeset
  alias HospitalManager.Utils.Auditable

  schema "counties" do
    field :code, :integer
    field :name, :string
    field :abbreviation, :string
    field :zone, :integer

    use HospitalManager.Utils.Auditable, user_module: HospitalManager.Accounts.User

    timestamps(type: :utc_datetime)
  end

  @doc false
  def changeset(county, attrs, current_user \\ nil) do
    county
    |> cast(attrs, [:code, :name, :abbreviation, :zone])
    |> validate_required([:code, :name, :abbreviation, :zone])
    |> Auditable.maybe_put_audit_fields(current_user)
  end
end
