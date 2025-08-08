# This file is responsible for configuring your application
# and its dependencies with the aid of the Config module.
#
# This configuration file is loaded before any dependency and
# is restricted to this project.

# General application configuration
import Config

config :hospital_manager,
  ecto_repos: [HospitalManager.Repo],
  generators: [timestamp_type: :utc_datetime]

config :hospital_manager,
  temp_xml_uploads_path: Path.join(System.tmp_dir!(), "hospital_manager_uploads")

# Configures the endpoint
config :hospital_manager, HospitalManagerWeb.Endpoint,
  url: [host: "localhost"],
  adapter: Bandit.PhoenixAdapter,
  render_errors: [
    formats: [html: HospitalManagerWeb.ErrorHTML, json: HospitalManagerWeb.ErrorJSON],
    layout: false
  ],
  pubsub_server: HospitalManager.PubSub,
  live_view: [signing_salt: "Kd7Ju4+G"]

config :hospital_manager, Oban,
  engine: Oban.Engines.Basic,
  repo: HospitalManager.Repo,
  queues: [
    default: 10,
    # A dedicated queue for XML imports with concurrency 5
    xml_import: 5
  ],
  plugins: [
    Oban.Plugins.Pruner
  ]

config :hospital_manager,
  id_salt: "a-much-better-salt-from-config-file"

# Configures the mailer
#
# By default it uses the "Local" adapter which stores the emails
# locally. You can see the emails in your browser, at "/dev/mailbox".
#
# For production it's recommended to configure a different adapter
# at the `config/runtime.exs`.
config :swoosh, api_client: Swoosh.ApiClient.Finch, finch_name: HospitalManager.Finch
config :hospital_manager, HospitalManager.Mailer, adapter: Swoosh.Adapters.Local
config :hospital_manager, HospitalManagerWeb.Gettext, locales: ~w(en ro), default_locale: "en"

# Configure esbuild (the version is required)
config :esbuild,
  version: "0.17.11",
  hospital_manager: [
    args:
      ~w(js/app.js --bundle --target=es2017 --outdir=../priv/static/assets --external:/fonts/* --external:/images/*),
    cd: Path.expand("../assets", __DIR__),
    env: %{"NODE_PATH" => Path.expand("../deps", __DIR__)}
  ]

# Configure tailwind (the version is required)
config :tailwind,
  version: "3.4.3",
  hospital_manager: [
    args: ~w(
      --config=tailwind.config.js
      --input=css/app.css
      --output=../priv/static/assets/app.css
    ),
    cd: Path.expand("../assets", __DIR__)
  ]

# Configures Elixir's Logger
config :logger, :console,
  format: "$time $metadata[$level] $message\n",
  metadata: [:request_id]

config :hospital_manager, :openapi,
  base_url: "https://api.openapi.ro",
  timeout: 15_000,
  cache_ttl: :timer.hours(24)

# Use Jason for JSON parsing in Phoenix
config :phoenix, :json_library, Jason

# Import environment specific config. This must remain at the bottom
# of this file so it overrides the configuration defined above.
import_config "#{config_env()}.exs"
