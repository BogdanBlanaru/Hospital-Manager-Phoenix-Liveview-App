defmodule HospitalManagerWeb.Utils do
  @moduledoc """
  A module for general-purpose web utility functions, including secure token signing.
  """

  @salt Application.compile_env!(:hospital_manager, :id_salt)
  @key_name :signed_id

  @doc """
  Signs an ID into a secure, URL-safe token.
  Returns nil if the provided ID is nil.
  """
  def sign_id(nil), do: nil

  def sign_id(id) do
    Phoenix.Token.sign(HospitalManagerWeb.Endpoint, @salt, %{@key_name => id})
  end

  @doc """
  Verifies a token and extracts the original ID. Returns `{:ok, id}` or `{:error, reason}`.
  """
  def verify_id(token) when is_binary(token) do
    case Phoenix.Token.verify(HospitalManagerWeb.Endpoint, @salt, token, max_age: 3600) do
      {:ok, payload} ->
        id = Map.get(payload, @key_name, Map.get(payload, Atom.to_string(@key_name)))

        if id, do: {:ok, id}, else: {:error, :missing_id_in_token}

      {:error, _reason} ->
        {:error, :invalid_token}
    end
  end

  def verify_id(_), do: {:error, :invalid_token}
end
