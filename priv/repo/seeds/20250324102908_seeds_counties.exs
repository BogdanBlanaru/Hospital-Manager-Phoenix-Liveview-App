if Mix.env() == :prod and System.get_env("ALLOW_PROD_SEEDING") != "true" do
  raise "Seeding in production is disabled. Set ALLOW_PROD_SEEDING=true to override."
end

require Logger
alias HospitalManager.Addresses.County
alias HospitalManager.Repo

NimbleCSV.define(Parser, separator: ";", escape: "\"")

csv_path =
  Path.join([:code.priv_dir(:hospital_manager), "repo/seeds", "counties.csv"])

Logger.info("Reading local CSV: #{csv_path}")

records =
  File.stream!(csv_path)
  |> Parser.parse_stream()
  |> Enum.map(fn
    [code, name, _fsj, abbreviation, zone] ->
      %{
        code: String.to_integer(code),
        name: name,
        abbreviation: abbreviation,
        zone: String.to_integer(zone),
        inserted_at: DateTime.utc_now() |> DateTime.truncate(:second),
        updated_at: DateTime.utc_now() |> DateTime.truncate(:second)
      }

    row ->
      Logger.debug("Skipping row due to unexpected format: #{inspect(row)}")
      nil
  end)
  |> Enum.reject(&is_nil/1)

Logger.info("Inserting counties into the database...")

Repo.transaction(fn ->
  Repo.insert_all(
    County,
    records,
    on_conflict: {:replace, [:name, :abbreviation, :zone, :updated_at]},
    conflict_target: :code
  )
end)

Logger.info("Counties seeded successfully!")
