defmodule HospitalManager.Repo.Migrations.AddObanJobsTable do
  use Ecto.Migration

  @doc """
  Migrates the database up to support Oban jobs.

  The version number corresponds to the required schema for the installed
  version of Oban (v2.19 requires version 12). For different Oban versions,
  this number may need to be updated according to the official Oban documentation.
  """
  def up do
    Oban.Migration.up(version: 12)
  end

  @doc """
  Reverts the Oban jobs table migration.

  Specifying `version: 1` ensures a full rollback of all Oban migrations,
  returning the database to a state before the Oban tables were created.
  """
  def down do
    Oban.Migration.down(version: 1)
  end
end
