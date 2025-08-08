defmodule HospitalManager.Addresses do
  @moduledoc """
  The Addresses context.
  """

  import Ecto.Query, warn: false

  alias HospitalManager.Addresses.{City, County}
  alias HospitalManager.Repo

  @doc """
  Returns the list of all cities.
  """
  def list_cities do
    Repo.all(City)
    |> Enum.map(&{&1.name, &1.id})
  end

  @doc """
  Returns the list of all counties.
  """
  def list_counties do
    Repo.all(County)
    |> Enum.map(&{&1.name, &1.id})
  end

  @doc """
  Creates a city with the given attributes and current_user for audit fields.
  Returns {:ok, city} on success, {:error, changeset} on failure.
  """
  def create_city(attrs, current_user \\ nil) do
    %City{}
    |> City.changeset(attrs, current_user)
    |> Repo.insert()
  end

  @doc """
  Creates a county with the given attributes and current_user for audit fields.
  Returns {:ok, county} on success, {:error, changeset} on failure.
  """
  def create_county(attrs, current_user \\ nil) do
    %County{}
    |> County.changeset(attrs, current_user)
    |> Repo.insert()
  end
end
