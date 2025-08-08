defmodule HospitalManager.InsuranceHouse do
  use Ecto.Schema
  import Ecto.Changeset

  @moduledoc """
  An Ecto schema for the `insurance_houses` table, using an integer ID by default.

  Represents a provider of insurance, with a unique name and timestamps.
  """

  schema "insurance_houses" do
    field :name, :string

    has_many :patients, HospitalManager.Patients.Patient

    timestamps()
  end

  @doc """
  Builds a changeset for an `InsuranceHouse` based on the given attributes.

  Ensures that the `:name` field is present and unique.

  ## Examples

      iex> changeset(%InsuranceHouse{}, %{name: "HealthFirst"})
      #Ecto.Changeset<...>

      iex> changeset(%InsuranceHouse{}, %{})
      #Ecto.Changeset<valid?: false, errors: [name: {"can't be blank", ...}]>
  """
  def changeset(%__MODULE__{} = insurance_house, attrs) do
    insurance_house
    |> cast(attrs, [:name])
    |> validate_required([:name])
    |> unique_constraint(:name)
  end
end
