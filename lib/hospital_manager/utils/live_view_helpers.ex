defmodule HospitalManager.Utils.LiveViewHelpers do
  @moduledoc """
  Utility helper functions for LiveView modules.
  Provides common functionality that can be reused across different LiveView components.
  """
  use Gettext, backend: HospitalManagerWeb.Gettext

  @doc """
  Converts LiveView upload error atoms to user-friendly translated strings.

  ## Examples
      iex> LiveViewHelpers.error_to_string(:too_large)
      "File is too large"

      iex> LiveViewHelpers.error_to_string(:not_accepted)
      "Unacceptable file type"
  """
  def error_to_string(:too_large), do: gettext("File is too large")
  def error_to_string(:not_accepted), do: gettext("Unacceptable file type")
  def error_to_string(:too_many_files), do: gettext("Too many files")
  def error_to_string(other), do: to_string(other)

  @doc """
  Helper function to extract upload errors from a LiveView upload entry.
  Returns a list of errors for the given upload entry.

  ## Examples
      # For a single upload entry
      iex> list_upload_errors(%{errors: [:too_large]})
      [:too_large]

      # For uploads with config name and entry ref
      iex> list_upload_errors(uploads, :my_upload, "ref123")
      [:too_large, :not_accepted]
  """
  def list_upload_errors(%{errors: errors}), do: errors

  def list_upload_errors(uploads, upload_config_name, entry_ref) when is_map(uploads) do
    case uploads[upload_config_name] do
      nil ->
        []

      upload_config ->
        case Enum.find(upload_config.entries, &(&1.ref == entry_ref)) do
          nil -> []
          entry -> Map.get(entry, :errors, [])
        end
    end
  end

  @doc """
  Encrypts an ID to be used in URLs for security purposes.
  Uses Phoenix's built-in encryption to prevent ID enumeration attacks.

  ## Examples
      iex> encrypt_id(123)
      "encrypted_string_here"
  """
  def encrypt_id(id) when is_integer(id) do
    Phoenix.Token.encrypt(HospitalManagerWeb.Endpoint, "id_salt", id)
  end

  def encrypt_id(id) when is_binary(id) do
    case Integer.parse(id) do
      {int_id, ""} -> encrypt_id(int_id)
      # Return as-is if it's not a valid integer string
      _ -> id
    end
  end

  @doc """
  Decrypts an encrypted ID from a URL parameter.
  Returns {:ok, id} on success or {:error, reason} on failure.

  ## Examples
      iex> decrypt_id("encrypted_string_here")
      {:ok, 123}

      iex> decrypt_id("invalid_token")
      {:error, :invalid}
  """
  def decrypt_id(encrypted_id) when is_binary(encrypted_id) do
    case Phoenix.Token.decrypt(HospitalManagerWeb.Endpoint, "id_salt", encrypted_id,
           max_age: 86_400
         ) do
      {:ok, id} -> {:ok, id}
      {:error, _reason} -> {:error, :invalid}
    end
  end

  @doc """
  Decrypts an encrypted ID and returns the integer ID directly.
  Returns nil if decryption fails.

  ## Examples
      iex> decrypt_id!(encrypted_id)
      123

      iex> decrypt_id!("invalid_token")
      nil
  """
  def decrypt_id!(encrypted_id) do
    case decrypt_id(encrypted_id) do
      {:ok, id} -> id
      {:error, _} -> nil
    end
  end
end
