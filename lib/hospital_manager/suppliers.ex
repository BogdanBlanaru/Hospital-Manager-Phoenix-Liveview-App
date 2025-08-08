defmodule HospitalManager.Suppliers do
  @moduledoc """
  The context for managing Suppliers with OpenAPI.ro integration.
  """
  import Ecto.Query, warn: false
  import HospitalManager.Utils.AuditQueryHelpers

  alias HospitalManager.Contracts.Supplier
  alias HospitalManager.ExternalApis.OpenApiClient
  alias HospitalManager.Repo
  alias HospitalManager.Utils.QueryHelpers

  require Logger

  @allowed_sorts [:name, :tin, :inserted_by, :updated_by]

  @doc """
  Returns a paginated list of non-deleted suppliers.
  """
  def list_suppliers(params \\ %{}) do
    sort_by = QueryHelpers.get_sort_by(params["sort_by"], @allowed_sorts, :name)
    sort_direction = QueryHelpers.get_sort_direction(params["sort_direction"])

    Supplier
    |> where([s], s.is_deleted == false)
    |> maybe_apply_filters(params)
    |> apply_sorting(sort_by, sort_direction)
    |> preload([:inserted_by, :updated_by])
    |> Repo.paginate(params)
  end

  defp maybe_apply_filters(query, params) do
    query
    |> maybe_filter_by_name(params["name"])
    |> maybe_filter_by_tin(params["tin"])
    |> maybe_filter_by_user(params["search_inserted_by"], :inserted_by)
    |> maybe_filter_by_user(params["search_updated_by"], :updated_by)
  end

  defp maybe_filter_by_name(query, term) when term in [nil, ""], do: query

  defp maybe_filter_by_name(query, term) do
    where(query, [s], ilike(s.name, ^"%#{term}%"))
  end

  defp maybe_filter_by_tin(query, term) when term in [nil, ""], do: query

  defp maybe_filter_by_tin(query, term) do
    where(query, [s], ilike(s.tin, ^"%#{term}%"))
  end

  defp apply_sorting(query, sort_by, sort_direction) do
    case sort_by do
      field when field in [:inserted_by, :updated_by] ->
        apply_audit_sorting(query, sort_by, sort_direction)

      field when field in [:name, :tin] ->
        order_by(query, [{^sort_direction, ^field}])

      _ ->
        order_by(query, [{:asc, :name}])
    end
  end

  @doc "Gets a single supplier by its ID."
  def get_supplier!(id), do: Repo.get!(Supplier, id)

  @doc "Creates a supplier and sets audit fields."
  def create_supplier(attrs, current_user) do
    %Supplier{}
    |> Supplier.changeset(attrs, current_user)
    |> Repo.insert()
  end

  @doc "Updates a supplier and sets the updater."
  def update_supplier(%Supplier{} = supplier, attrs, current_user) do
    supplier
    |> Supplier.changeset(attrs, current_user)
    |> Repo.update()
  end

  @doc "Soft-deletes a supplier."
  def delete_supplier(%Supplier{} = supplier, current_user) do
    supplier
    |> Supplier.changeset(%{is_deleted: true}, current_user)
    |> Repo.update()
  end

  @doc "Creates a changeset for a supplier, used by the form component."
  def change_supplier(%Supplier{} = supplier, attrs, current_user) do
    Supplier.changeset(supplier, attrs, current_user)
  end

  @doc """
  Looks up company information by CUI using OpenAPI.ro.
  """
  def lookup_company_by_cui(cui) when is_binary(cui) do
    case OpenApiClient.get_company_info(cui) do
      {:ok, company_data} ->
        {:ok, map_api_data_to_attrs(company_data)}

      {:error, reason} ->
        {:error, reason}
    end
  end

  @doc """
  Updates a supplier with fresh data from OpenAPI.ro.
  """
  def refresh_supplier_from_api(%Supplier{tin: tin} = supplier, _current_user) do
    case OpenApiClient.get_company_info(tin, cache: false) do
      {:ok, api_data} ->
        api_attrs = map_api_data_to_attrs(api_data)

        supplier
        |> Supplier.api_import_changeset(api_attrs, :openapi)
        |> Repo.update()

      {:error, reason} ->
        Logger.warning("Failed to refresh supplier #{supplier.id} from API: #{inspect(reason)}")
        {:error, reason}
    end
  end

  # Private helper functions
  defp map_api_data_to_attrs(api_data) do
    %{
      "name" => api_data.name,
      "tin" => api_data.cui,
      "registration_number" => api_data.registration_number,
      "address" => api_data.address,
      "county" => api_data.county,
      "locality" => api_data.locality,
      "street" => api_data.street,
      "postal_code" => api_data.postal_code,
      "phone" => api_data.phone,
      "email" => api_data.email,
      "website" => api_data.website,
      "status" => api_data.status,
      "registration_date" => api_data.registration_date,
      "vat_registered" => api_data.vat_registered,
      "vat_number" => api_data.vat_number,
      "caen_code" => api_data.caen_code,
      "caen_description" => api_data.caen_description
    }
    |> Enum.reject(fn {_k, v} -> is_nil(v) end)
    |> Map.new()
  end
end
