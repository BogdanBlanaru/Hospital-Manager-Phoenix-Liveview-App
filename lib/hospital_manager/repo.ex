defmodule HospitalManager.Repo do
  use Ecto.Repo,
    otp_app: :hospital_manager,
    adapter: Ecto.Adapters.Postgres

  use Scrivener, page_size: 15
end
