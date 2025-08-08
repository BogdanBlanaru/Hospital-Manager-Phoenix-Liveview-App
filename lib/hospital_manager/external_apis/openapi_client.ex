defmodule HospitalManager.ExternalApis.OpenApiClient do
  @moduledoc """
  Client for OpenAPI.ro - Romanian company information API.
  """

  require Logger

  @base_url Application.compile_env(
              :hospital_manager,
              [:openapi, :base_url],
              "https://api.openapi.ro"
            )
  @timeout Application.compile_env(:hospital_manager, [:openapi, :timeout], 15_000)
  @cache_ttl Application.compile_env(:hospital_manager, [:openapi, :cache_ttl], :timer.hours(24))

  @doc """
  Retrieves company information by CUI.
  """
  def get_company_info(cui, opts \\ []) do
    cui = sanitize_cui(cui)

    if valid_cui?(cui) do
      case should_use_cache?(opts) do
        true -> get_with_cache(cui)
        false -> fetch_from_api(cui)
      end
    else
      {:error, :invalid_cui}
    end
  end

  @doc """
  Tests connectivity with OpenAPI.ro API.
  """
  def test_connection do
    case get_company_info("14837428", cache: false) do
      {:ok, company} ->
        Logger.info("OpenAPI.ro test successful: #{company.name}")
        {:ok, :connection_ok}

      {:error, reason} ->
        Logger.error("OpenAPI.ro test failed: #{inspect(reason)}")
        {:error, reason}
    end
  end

  # Private functions
  defp should_use_cache?(opts) do
    Keyword.get(opts, :cache, true) and not Keyword.get(opts, :force_refresh, false)
  end

  defp get_with_cache(cui) do
    cache_key = "openapi_company_#{cui}"

    case Cachex.get(:company_cache, cache_key) do
      {:ok, nil} ->
        case fetch_from_api(cui) do
          {:ok, company_data} = result ->
            Cachex.put(:company_cache, cache_key, company_data, ttl: @cache_ttl)
            result

          error ->
            error
        end

      {:ok, cached_data} ->
        {:ok, cached_data}

      {:error, _} ->
        fetch_from_api(cui)
    end
  end

  defp fetch_from_api(cui) do
    api_key = get_api_key()

    if is_nil(api_key) do
      {:error, :missing_api_key}
    else
      headers = build_headers(api_key)
      url = "#{@base_url}/api/companies/#{cui}"

      Logger.info("OpenAPI.ro request for CUI #{cui}")

      request = Finch.build(:get, url, headers)

      case Finch.request(request, HospitalManager.Finch, receive_timeout: @timeout) do
        {:ok, %Finch.Response{status: 200, body: body}} ->
          parse_success_response(body, cui)

        {:ok, %Finch.Response{status: 404}} ->
          {:error, :company_not_found}

        {:ok, %Finch.Response{status: 401}} ->
          {:error, :invalid_api_key}

        {:ok, %Finch.Response{status: 429}} ->
          {:error, :rate_limit_exceeded}

        {:ok, %Finch.Response{status: status, body: body}} ->
          Logger.error("OpenAPI.ro error #{status}: #{body}")
          {:error, :api_error}

        {:error, %Mint.TransportError{reason: :timeout}} ->
          Logger.error("OpenAPI.ro request timeout for CUI #{cui}")
          {:error, :network_error}

        {:error, reason} ->
          Logger.error("OpenAPI.ro request failed: #{inspect(reason)}")
          {:error, :network_error}
      end
    end
  end

  defp parse_success_response(body, cui) do
    case Jason.decode(body) do
      {:ok, data} when is_map(data) ->
        {:ok, normalize_company_data(data, cui)}

      {:ok, _invalid} ->
        {:error, :invalid_response}

      {:error, _} ->
        {:error, :invalid_json}
    end
  end

  defp normalize_company_data(raw_data, cui) do
    %{
      name: get_field(raw_data, ["denumire", "name"]),
      cui: cui,
      registration_number: get_field(raw_data, ["numar_reg_com", "reg_com"]),
      address: format_address(raw_data),
      county: get_field(raw_data, ["judet", "county"]),
      locality: get_field(raw_data, ["localitate", "locality"]),
      street: get_field(raw_data, ["strada", "street"]),
      postal_code: get_field(raw_data, ["cod_postal", "postal_code"]),
      phone: get_field(raw_data, ["telefon", "phone"]),
      email: get_field(raw_data, ["email"]),
      website: get_field(raw_data, ["website", "web"]),
      status: get_field(raw_data, ["stare", "status"]),
      registration_date: parse_date(get_field(raw_data, ["data_infiintare"])),
      vat_registered: get_field(raw_data, ["platitor_tva"]) || false,
      vat_number: get_field(raw_data, ["cod_tva"]),
      caen_code: get_field(raw_data, ["caen_principal", "main_caen"]),
      caen_description: get_field(raw_data, ["activitate_principala"]),
      provider: :openapi,
      last_updated: DateTime.utc_now()
    }
  end

  defp get_field(data, keys) when is_map(data) and is_list(keys) do
    Enum.find_value(keys, fn key ->
      case Map.get(data, key) do
        value when is_binary(value) and value != "" -> String.trim(value)
        _ -> nil
      end
    end)
  end

  defp format_address(data) do
    components =
      [
        get_field(data, ["strada", "street"]),
        get_field(data, ["numar", "number"]),
        get_field(data, ["localitate", "locality"]),
        get_field(data, ["judet", "county"])
      ]
      |> Enum.filter(&(&1 != nil))
      |> Enum.join(", ")

    case components do
      "" -> get_field(data, ["adresa", "address"])
      formatted -> formatted
    end
  end

  defp parse_date(nil), do: nil

  defp parse_date(date_string) when is_binary(date_string) do
    case Date.from_iso8601(date_string) do
      {:ok, date} -> date
      {:error, _} -> nil
    end
  end

  defp parse_date(_), do: nil

  defp get_api_key do
    case Application.get_env(:hospital_manager, :openapi) do
      nil -> nil
      config -> Keyword.get(config, :api_key)
    end
  end

  defp build_headers(api_key) do
    [
      {"x-api-key", api_key},
      {"content-type", "application/json"},
      {"accept", "application/json"},
      {"user-agent", "HospitalManager/1.0"}
    ]
  end

  defp sanitize_cui(cui) when is_binary(cui) do
    cui
    |> String.upcase()
    |> String.replace("RO", "")
    |> String.replace(~r/[^0-9]/, "")
    |> String.trim()
  end

  defp sanitize_cui(cui) when is_integer(cui), do: to_string(cui)
  defp sanitize_cui(cui), do: to_string(cui) |> sanitize_cui()

  defp valid_cui?(cui) when is_binary(cui) do
    String.match?(cui, ~r/^\d{2,10}$/)
  end

  defp valid_cui?(_), do: false
end
