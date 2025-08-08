defmodule HospitalManager.Addresses.City do
  @moduledoc """
  Defines a `City` struct.
  """

  use Ecto.Schema
  import Ecto.Changeset
  alias HospitalManager.Utils.Auditable

  schema "cities" do
    field :code, :integer
    field :name, :string
    field :postal_code, :integer
    field :category, :integer
    field :region, :integer

    belongs_to :county, HospitalManager.Addresses.County

    belongs_to :parent, HospitalManager.Addresses.City,
      foreign_key: :parent_id,
      references: :id

    use HospitalManager.Utils.Auditable, user_module: HospitalManager.Accounts.User

    timestamps(type: :utc_datetime)
  end

  @doc false
  def changeset(city, attrs, current_user \\ nil) do
    city
    |> cast(attrs, [:code, :name, :postal_code, :county_id, :parent_id, :category, :region])
    |> validate_required([:code, :name, :county_id, :category, :region])
    |> Auditable.maybe_put_audit_fields(current_user)
  end
end
