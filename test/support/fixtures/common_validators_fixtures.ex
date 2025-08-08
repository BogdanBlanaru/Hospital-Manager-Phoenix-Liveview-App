defmodule HospitalManager.CommonValidatorsFixtures do
  @moduledoc """
  This module defines test helpers for creating
  changesets for the `HospitalManager.CommonValidators` module
  containing validator functions.
  """

  def user_changeset_fixture(attrs \\ %{}, fields \\ []) do
    %HospitalManager.Accounts.User{}
    |> Ecto.Changeset.cast(attrs, fields)
  end
end
