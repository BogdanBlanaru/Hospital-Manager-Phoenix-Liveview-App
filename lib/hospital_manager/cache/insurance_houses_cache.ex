defmodule HospitalManager.Cache.InsuranceHousesCache do
  @moduledoc """
  A simple Cachex wrapper that caches the list of `InsuranceHouse` entries.
  The cache is invalidated automatically based on a TTL (e.g., 30 days).
  """

  alias HospitalManager.InsuranceHouse
  alias HospitalManager.Repo

  # iată numele exact cu care ai pornit Cachex în supervisor
  @cache_name HospitalManager.Cache.InsuranceHousesCache
  @cache_key :all

  @ttl_in_seconds 30 * 24 * 60 * 60

  @doc """
  Retrieves the list of `InsuranceHouse` structs. If the value is present
  in the cache and has not expired, it returns the cached list. Otherwise,
  it queries the database, stores the result in the cache with the specified
  TTL, and returns that value.

  ## Returns

    - A list of `%InsuranceHouse{}` structs.

  ## Examples

      iex> HospitalManager.Cache.InsuranceHousesCache.fetch_insurance_houses()
      [%InsuranceHouse{id: 1, name: "HealthFirst", ...}, ...]

  """
  @spec fetch_insurance_houses() :: list(InsuranceHouse.t())
  def fetch_insurance_houses do
    case Cachex.get(@cache_name, @cache_key) do
      {:ok, nil} ->
        load_and_cache()

      {:ok, cached_value} ->
        cached_value

      {:error, _reason} ->
        load_and_cache()
    end
  end

  defp load_and_cache do
    insurance_houses = Repo.all(InsuranceHouse)

    Cachex.put(@cache_name, @cache_key, insurance_houses, ttl: :timer.seconds(@ttl_in_seconds))

    insurance_houses
  end

  @doc """
  Forces invalidation of the cached entry by deleting the `:all` key.
  Useful when, for example, an insurance house is created or deleted in
  the UI and you want to force an immediate reload on the next fetch.

  ## Returns

    - `:ok` on success.
    - `{:error, reason}` if deletion fails.

  ## Examples

      iex> HospitalManager.Cache.InsuranceHousesCache.invalidate_cache()
      :ok
  """
  @spec invalidate_cache() :: :ok | {:error, term()}
  def invalidate_cache do
    Cachex.del(@cache_name, @cache_key)
    :ok
  end
end
