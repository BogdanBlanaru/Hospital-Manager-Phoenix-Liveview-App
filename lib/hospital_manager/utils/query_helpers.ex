defmodule HospitalManager.Utils.QueryHelpers do
  @moduledoc """
  Helper functions for composing Ecto queries dynamically.
  """

  import Ecto.Query

  @doc """
  Applies a case-insensitive filter on a given field, unless the value is blank.
  """
  def maybe_filter(query, _field, nil), do: query
  def maybe_filter(query, _field, ""), do: query

  def maybe_filter(%Ecto.Query{from: %{source: {_table_name, schema}}} = query, field, value)
      when is_atom(field) do
    case schema.__schema__(:type, field) do
      :string ->
        from x in query, where: ilike(field(x, ^field), ^"%#{value}%")

      :binary ->
        from x in query, where: ilike(field(x, ^field), ^"%#{value}%")

      _other ->
        query
    end
  end

  # fallback if query structure is not matched or field is not an atom
  def maybe_filter(query, _field, _value), do: query

  @doc """
  Returns a valid sort direction as an atom (`:asc` or `:desc`), with fallback to `:asc`.
  """
  def get_sort_direction(dir) when dir in ["asc", :asc], do: :asc
  def get_sort_direction(dir) when dir in ["desc", :desc], do: :desc
  def get_sort_direction(_), do: :asc

  @doc """
  Returns the atom of the field to sort by if it's in the list of allowed fields, otherwise returns default.
  """
  def get_sort_by(field, allowed_fields \\ [], default \\ :inserted_at)

  def get_sort_by(field, allowed_fields, default) when is_binary(field) do
    atom_field = String.to_existing_atom(field)
    if atom_field in allowed_fields, do: atom_field, else: default
  rescue
    ArgumentError -> default
  end

  def get_sort_by(field, allowed_fields, default) when is_atom(field) do
    if field in allowed_fields, do: field, else: default
  end

  def get_sort_by(_, _, default), do: default

  @doc """
  Parses the page number from params, defaulting to 1.
  """
  def get_page_number(nil), do: 1
  def get_page_number(p) when is_integer(p), do: p
  def get_page_number(p) when is_binary(p), do: String.to_integer(p)
  def get_page_number(_), do: 1
end
