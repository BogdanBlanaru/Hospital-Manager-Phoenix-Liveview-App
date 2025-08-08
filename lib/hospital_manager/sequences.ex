defmodule HospitalManager.Sequences do
  @moduledoc """
  The Sequences context.

  This module provides CRUD operations for managing document number sequences.
  It handles creating, reading, updating, and deleting sequence configurations
  that are used to generate sequential document numbers throughout the system.
  """

  import Ecto.Query, warn: false
  import HospitalManager.Utils.AuditQueryHelpers

  alias HospitalManager.Repo
  alias HospitalManager.Sequences.Sequence

  @doc """
  Returns the list of sequences (excluding soft-deleted ones).

  ## Examples

      iex> list_sequences()
      [%Sequence{}, ...]

  """
  def list_sequences do
    from(s in Sequence, where: is_nil(s.deleted_at), preload: [:inserted_by, :updated_by])
    |> Repo.all()
  end

  @doc """
  Returns a paginated list of sequences with filtering and sorting.
  """
  def list_sequences_paginated(params \\ %{}) do
    sort_by = String.to_atom(params["sort_by"] || "doc_type")
    sort_direction = String.to_atom(params["sort_direction"] || "asc")
    page_number = parse_page_param(params["page"], 1)

    base_query =
      from(s in Sequence, where: is_nil(s.deleted_at), preload: [:inserted_by, :updated_by])

    filtered_query = apply_filters(base_query, params)
    ordered_query = apply_sorting(filtered_query, sort_by, sort_direction)

    Repo.paginate(ordered_query, page: page_number, page_size: 15)
  end

  defp apply_filters(query, params) do
    query
    |> maybe_filter_by_doc_type(params["search_doc_type"])
    |> maybe_filter_by_prefix(params["search_prefix"])
    |> maybe_filter_by_user(params["search_inserted_by"], :inserted_by)
    |> maybe_filter_by_user(params["search_updated_by"], :updated_by)
  end

  defp maybe_filter_by_doc_type(query, term) when term in [nil, ""], do: query

  defp maybe_filter_by_doc_type(query, term) do
    where(query, [s], ilike(s.doc_type, ^"%#{term}%"))
  end

  defp maybe_filter_by_prefix(query, term) when term in [nil, ""], do: query

  defp maybe_filter_by_prefix(query, term) do
    where(query, [s], ilike(s.prefix, ^"%#{term}%"))
  end

  defp apply_sorting(query, sort_by, sort_direction) do
    case sort_by do
      field when field in [:inserted_by, :updated_by] ->
        apply_audit_sorting(query, sort_by, sort_direction)

      field
      when field in [:doc_type, :prefix, :current_value, :initial_value, :increment, :num_length] ->
        order_by(query, [s], [{^sort_direction, field(s, ^field)}])

      _ ->
        order_by(query, [s], [{^sort_direction, :doc_type}])
    end
  end

  @doc """
  Gets a single sequence by ID (excluding soft-deleted ones).

  Raises `Ecto.NoResultsError` if the Sequence does not exist or is soft-deleted.

  ## Examples

      iex> get_sequence!(123)
      %Sequence{}

      iex> get_sequence!(456)
      ** (Ecto.NoResultsError)

  """
  def get_sequence!(id) do
    from(s in Sequence, where: s.id == ^id and is_nil(s.deleted_at))
    |> Repo.one!()
  end

  @doc """
  Gets a sequence by document type.

  Returns `nil` if no sequence exists for the given document type.

  ## Examples

      iex> get_sequence_by_doc_type("invoice")
      %Sequence{}

      iex> get_sequence_by_doc_type("nonexistent")
      nil

  """
  def get_sequence_by_doc_type(doc_type) do
    from(s in Sequence, where: s.doc_type == ^doc_type and is_nil(s.deleted_at))
    |> Repo.one()
  end

  @doc """
  Creates a sequence.

  ## Examples

      iex> create_sequence(%{field: value}, current_user)
      {:ok, %Sequence{}}

      iex> create_sequence(%{field: bad_value}, current_user)
      {:error, %Ecto.Changeset{}}

  """
  def create_sequence(attrs \\ %{}, current_user \\ nil) do
    attrs =
      attrs
      |> Enum.map(fn
        {key, value} when is_atom(key) -> {Atom.to_string(key), value}
        {key, value} -> {key, value}
      end)
      |> Map.new()

    attrs =
      case Map.has_key?(attrs, "current_value") do
        true -> attrs
        false -> Map.put(attrs, "current_value", Map.get(attrs, "initial_value", "1"))
      end

    %Sequence{}
    |> Sequence.changeset(attrs, current_user)
    |> Repo.insert()
  end

  @doc """
  Updates a sequence.

  ## Examples

      iex> update_sequence(sequence, %{field: new_value}, current_user)
      {:ok, %Sequence{}}

      iex> update_sequence(sequence, %{field: bad_value}, current_user)
      {:error, %Ecto.Changeset{}}

  """
  def update_sequence(%Sequence{} = sequence, attrs, current_user \\ nil) do
    sequence
    |> Sequence.changeset(attrs, current_user)
    |> Repo.update()
  end

  @doc """
  Soft deletes a sequence by setting deleted_at timestamp.

  ## Examples

      iex> delete_sequence(sequence, current_user)
      {:ok, %Sequence{}}

      iex> delete_sequence(sequence, current_user)
      {:error, %Ecto.Changeset{}}

  """
  def delete_sequence(%Sequence{} = sequence, current_user \\ nil) do
    sequence
    |> Sequence.changeset(%{deleted_at: DateTime.utc_now()}, current_user)
    |> Repo.update()
  end

  @doc """
  Returns an `%Ecto.Changeset{}` for tracking sequence changes.

  ## Examples

      iex> change_sequence(sequence)
      %Ecto.Changeset{data: %Sequence{}}

  """
  def change_sequence(%Sequence{} = sequence, attrs \\ %{}, current_user \\ nil) do
    Sequence.changeset(sequence, attrs, current_user)
  end

  @doc """
  Gets the next number in a sequence for a given document type.

  This function retrieves the sequence, increments the current value,
  and returns the formatted number with prefix and padding.

  ## Examples

      iex> get_next_number("invoice")
      {:ok, "INV-001001"}

      iex> get_next_number("nonexistent")
      {:error, :sequence_not_found}

  """
  def get_next_number(doc_type) do
    Repo.transaction(fn ->
      sequence =
        Repo.one!(
          from s in Sequence,
            where: s.doc_type == ^doc_type and is_nil(s.deleted_at),
            lock: "FOR UPDATE"
        )

      next_value = (sequence.current_value || sequence.initial_value) + sequence.increment
      formatted_number = format_sequence_number(sequence, next_value)

      sequence
      |> Sequence.changeset(%{current_value: next_value})
      |> Repo.update!()

      formatted_number
    end)
  rescue
    Ecto.NoResultsError -> {:error, :sequence_not_found}
  end

  @doc """
  Formats a sequence number with prefix and padding.

  ## Examples

      iex> format_sequence_number(%Sequence{prefix: "INV-", num_length: 6}, 1001)
      "INV-001001"

      iex> format_sequence_number(%Sequence{prefix: "", num_length: nil}, 5)
      "5"

  """
  def format_sequence_number(%Sequence{} = sequence, number) do
    formatted_number =
      if sequence.num_length do
        String.pad_leading(to_string(number), sequence.num_length, "0")
      else
        to_string(number)
      end

    "#{sequence.prefix}#{formatted_number}"
  end

  @doc """
  Initializes a sequence if it doesn't exist for the given document type.

  ## Examples

      iex> ensure_sequence_exists("invoice", %{prefix: "INV-", num_length: 6}, current_user)
      {:ok, %Sequence{}}

      iex> ensure_sequence_exists("invoice", %{}, current_user)
      {:ok, %Sequence{}} # Returns existing sequence

  """
  def ensure_sequence_exists(doc_type, attrs \\ %{}, current_user \\ nil) do
    case get_sequence_by_doc_type(doc_type) do
      nil ->
        attrs = Map.put(attrs, :doc_type, doc_type)
        create_sequence(attrs, current_user)

      existing_sequence ->
        {:ok, existing_sequence}
    end
  end

  defp parse_page_param(page_param, _default) when is_integer(page_param), do: page_param

  defp parse_page_param(page_param, default) when is_binary(page_param) do
    case Integer.parse(page_param) do
      {page, ""} when page > 0 -> page
      _ -> default
    end
  end

  defp parse_page_param(_, default), do: default
end
