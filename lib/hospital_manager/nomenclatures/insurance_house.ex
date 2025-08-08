defmodule HospitalManager.Nomenclatures.InsuranceHouse do
  use Ecto.Schema

  @moduledoc """
  Provides functions to manage insurance houses with caching.

  - list_insurance_houses/0: Returns all insurance houses, loading from cache if available.
  - get_insurance_house!/1: Retrieves a single insurance house by ID, checking cache first.
  - create_insurance_house/1: Creates a new insurance house and invalidates the cache.
  - update_insurance_house/2: Updates an existing insurance house and invalidates the cache.
  - delete_insurance_house/1: Deletes an insurance house and invalidates the cache.
  """

  alias HospitalManager.Cache.InsuranceHousesCache
  alias HospitalManager.Repo

  @doc """
  Returns the list of insurance houses. Loads from cache if present;
  otherwise queries the database and populates the cache.
  """
  def list_insurance_houses do
    InsuranceHousesCache.fetch_insurance_houses()
  end

  @doc """
  Retrieves a single insurance house by ID. Checks the cache first;
  if not found, loads from the database and refreshes the cache.
  """
  def get_insurance_house!(id) do
    insurance_houses = InsuranceHousesCache.fetch_insurance_houses()

    case Enum.find(insurance_houses, &(&1.id == id)) do
      nil ->
        ih = Repo.get!(InsuranceHouse, id)
        _ = InsuranceHousesCache.invalidate_cache()
        _ = InsuranceHousesCache.fetch_insurance_houses()
        ih

      ih ->
        ih
    end
  end
end
