defmodule HospitalManager.Utils.DataConverter do
  @moduledoc """
  A utility module for converting data types, particularly from string representations.

  These functions are designed to safely handle `nil`, empty strings, and other
  potentially problematic inputs, returning a consistent type or `nil`.
  """
  require Logger

  @doc """
  Converts a value to a boolean.

  Recognizes "true", "1" as `true`. It treats `nil`, empty strings, "0", "false",
  and any other value as `false`.
  """
  def to_boolean(nil), do: false
  def to_boolean(""), do: false
  def to_boolean("0"), do: false
  def to_boolean("false"), do: false
  def to_boolean("1"), do: true
  def to_boolean("true"), do: true
  def to_boolean(val) when is_boolean(val), do: val
  def to_boolean(_other), do: false

  @doc """
  Converts a value to an integer.

  Returns `nil` if the input is `nil`, an empty string, or cannot be parsed into an integer.
  It correctly handles values that are already integers.
  """
  def to_integer(nil), do: nil
  def to_integer(""), do: nil
  def to_integer(int_val) when is_integer(int_val), do: int_val

  def to_integer(str_val) when is_binary(str_val) do
    case Integer.parse(String.trim(str_val)) do
      {int_val, ""} -> int_val
      _ -> nil
    end
  end

  def to_integer(_other), do: nil

  @doc """
  Converts a value to a `Decimal`.

  Returns `nil` if the input is `nil`, an empty string, or not a valid decimal representation.
  """
  def to_decimal(nil), do: nil
  def to_decimal(""), do: nil
  def to_decimal(dec_val) when is_struct(dec_val, Decimal), do: dec_val

  def to_decimal(str_val) when is_binary(str_val) do
    case safe_new_decimal(str_val) do
      {:ok, decimal} -> decimal
      :error -> nil
    end
  end

  def to_decimal(_other), do: nil

  defp safe_new_decimal(str) do
    {:ok, Decimal.new(String.trim(str))}
  rescue
    error in [ArgumentError, Decimal.Error] ->
      Logger.debug(fn -> "Could not parse decimal from '#{str}': #{inspect(error)}" end)
      :error
  end

  @doc """
  Converts a value to a `Date`.

  Returns `nil` if the input is `nil`, an empty string, or not a valid ISO 8601 date string.
  """
  def to_date(nil), do: nil
  def to_date(""), do: nil
  def to_date(date_val) when is_struct(date_val, Date), do: date_val

  def to_date(str_val) when is_binary(str_val) do
    case Date.from_iso8601(String.trim(str_val)) do
      {:ok, date} -> date
      _ -> nil
    end
  end

  def to_date(_other), do: nil
end
