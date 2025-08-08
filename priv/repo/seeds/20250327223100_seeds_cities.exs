if Mix.env() == :prod and System.get_env("ALLOW_PROD_SEEDING") != "true" do
  raise "Seeding in production is disabled. Set ALLOW_PROD_SEEDING=true to override."
end

require Logger
alias HospitalManager.Addresses.{City, County}
alias HospitalManager.Seeds.Helpers
alias HospitalManager.Repo
import Ecto.Query, only: [from: 2]

defmodule HospitalManager.Seeds.Helpers do
  @skip_county_category 40

  require Logger
  alias HospitalManager.Addresses.{City, County}
  alias HospitalManager.Repo

  def reduce_city_row(
        [
          code_str,
          name,
          postal_code_str,
          county_code_str,
          parent_id_str,
          category_str,
          _niv,
          _med,
          region_str | _
        ],
        {records, parent_map},
        county_codes
      ) do
    code = String.to_integer(code_str)
    parent = String.to_integer(parent_id_str)
    category = String.to_integer(category_str)

    if category == @skip_county_category or MapSet.member?(county_codes, code) do
      {records, parent_map}
    else
      case Repo.get_by(County, code: String.to_integer(county_code_str)) do
        nil ->
          Logger.debug("Skipping city #{code}: county not found")
          {records, parent_map}

        county ->
          record = %{
            code: code,
            name: name,
            postal_code: if(postal_code_str != "0", do: String.to_integer(postal_code_str)),
            county_id: county.id,
            parent_id: nil,
            category: category,
            region: String.to_integer(region_str),
            inserted_at: DateTime.utc_now() |> DateTime.truncate(:second),
            updated_at: DateTime.utc_now() |> DateTime.truncate(:second)
          }

          {[record | records], Map.put(parent_map, code, parent)}
      end
    end
  end

  def reduce_city_row(_, acc, _), do: acc

  def update_city_parent_and_county(city_code, raw_parent, inserted_map, county_codes) do
    if Map.get(inserted_map, city_code) do
      cond do
        MapSet.member?(county_codes, raw_parent) ->
          :ok

        parent = Map.get(inserted_map, raw_parent) ->
          Repo.update_all(
            from(c in City, where: c.code == ^city_code),
            set: [parent_id: parent.id, county_id: parent.county_id]
          )

        true ->
          Logger.debug("No parent or county for city #{city_code}, raw_parent=#{raw_parent}")
      end
    else
      Logger.debug("City #{city_code} not inserted")
    end
  end
end

NimbleCSV.define(Parser, separator: ",", escape: "\"")

csv_path =
  Path.join([:code.priv_dir(:hospital_manager), "repo/seeds", "cities.csv"])

Logger.info("Reading local CSV for cities: #{csv_path}")

county_codes_set =
  Repo.all(County) |> Enum.map(& &1.code) |> MapSet.new()

{city_records, parent_map} =
  File.stream!(csv_path)
  |> Parser.parse_stream()
  |> Enum.reduce({[], %{}}, fn row, acc ->
    Helpers.reduce_city_row(row, acc, county_codes_set)
  end)

Logger.info("Inserting city records (first pass)...")

Enum.chunk_every(city_records, 5_000)
|> Enum.each(fn chunk ->
  Repo.transaction(fn ->
    Repo.insert_all(
      City,
      chunk,
      on_conflict: {:replace, [:name, :postal_code, :county_id, :category, :region, :updated_at]},
      conflict_target: :code
    )
  end)
end)

inserted_map =
  Repo.all(City)
  |> Enum.into(%{}, fn city -> {city.code, city} end)

Logger.info("Updating parent links for cities...")

Enum.each(parent_map, fn {city_code, raw_parent} ->
  Helpers.update_city_parent_and_county(city_code, raw_parent, inserted_map, county_codes_set)
end)

Logger.info("Cities seeded successfully!")
