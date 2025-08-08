defmodule HospitalManager.Utils.Auditable do
  @moduledoc """
  Provides auditable fields (inserted_by_id, updated_by_id)
  and associations to Ecto schemas.
  """

  defmacro __using__(opts) do
    user_module = Keyword.fetch!(opts, :user_module)

    quote do
      import Ecto.Schema

      @doc """
      Injects auditable fields into the schema.
      """

      belongs_to :inserted_by, unquote(user_module), foreign_key: :inserted_by_id, type: :id
      belongs_to :updated_by, unquote(user_module), foreign_key: :updated_by_id, type: :id
    end
  end

  import Ecto.Changeset

  @doc """
  Adds auditing fields to an Ecto changeset.
  It automatically sets the `inserted_by_id` and `updated_by_id` fields based on the
  `HospitalManager.Accounts.User` schema.
  Usage:

      changeset = %YourSchema{}
      |> maybe_put_audit_fields(current_user)
  """
  def maybe_put_audit_fields(changeset, current_user \\ nil) do
    changeset
    |> then(fn changeset ->
      if current_user do
        put_audit_fields(changeset, current_user)
      else
        changeset
      end
    end)
  end

  defp put_audit_fields(changeset, %HospitalManager.Accounts.User{id: user_id}) do
    changeset
    |> maybe_put_inserted_by_id(user_id)
    |> put_change(:updated_by_id, user_id)
  end

  defp maybe_put_inserted_by_id(changeset, user_id) do
    case get_field(changeset, :inserted_by_id) do
      nil -> put_change(changeset, :inserted_by_id, user_id)
      _ -> changeset
    end
  end
end
