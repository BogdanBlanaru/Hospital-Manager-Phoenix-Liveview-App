defmodule HospitalManager.Utils.AuditQueryHelpers do
  @moduledoc """
  Reusable functions for audit filtering and sorting in queries.
  """

  import Ecto.Query, warn: false

  @doc """
  Applies audit user filtering to a query.
  """
  def maybe_filter_by_user(query, term, _assoc_name) when term in [nil, ""], do: query

  def maybe_filter_by_user(query, term, assoc_name) do
    alias_name = get_user_alias(assoc_name)

    query
    |> maybe_join_user(assoc_name, alias_name)
    |> where(
      [..., {^alias_name, u}],
      ilike(
        fragment("CONCAT(COALESCE(?, ''), ' ', COALESCE(?, ''))", u.first_name, u.last_name),
        ^"%#{term}%"
      ) or
        ilike(u.email, ^"%#{term}%")
    )
  end

  @doc """
  Applies audit user sorting to a query.
  """
  def apply_audit_sorting(query, sort_by, sort_direction)
      when sort_by in [:inserted_by, :updated_by] do
    alias_name = get_user_alias(sort_by)

    query
    |> maybe_join_user(sort_by, alias_name)
    |> order_by(
      [..., {^alias_name, u}],
      [
        {^sort_direction,
         fragment("CONCAT(COALESCE(?, ''), ' ', COALESCE(?, ''))", u.first_name, u.last_name)}
      ]
    )
  end

  def apply_audit_sorting(query, _sort_by, _sort_direction), do: query

  @doc """
  Joins user association if not already joined.
  Handles different query structures automatically.
  """
  def maybe_join_user(query, assoc_name, alias_name \\ nil) do
    alias_name = alias_name || get_user_alias(assoc_name)

    if has_named_binding?(query, alias_name) do
      query
    else
      join(query, :left, [main, ...], u in assoc(main, ^assoc_name), as: ^alias_name)
    end
  end

  @doc """
  Gets the standard alias name for user associations.
  """
  def get_user_alias(:inserted_by), do: :inserted_by_user
  def get_user_alias(:updated_by), do: :updated_by_user
end
