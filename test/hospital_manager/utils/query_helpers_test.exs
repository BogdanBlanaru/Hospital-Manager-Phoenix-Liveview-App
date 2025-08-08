defmodule HospitalManager.Utils.QueryHelpersTest do
  use ExUnit.Case, async: true

  import Ecto.Query
  import HospitalManager.Utils.QueryHelpers

  # Minimal schema for testing
  defmodule DummySchema do
    use Ecto.Schema

    schema "dummy_items" do
      field :name, :string
      field :code, :string
      field :count, :integer
      field :active, :boolean
    end
  end

  describe "maybe_filter/3" do
    setup do
      base_query = from(d in DummySchema)
      {:ok, base_query: base_query}
    end

    test "returns the same query when value is nil", %{base_query: base_query} do
      assert maybe_filter(base_query, :name, nil) == base_query
    end

    test "returns the same query when value is an empty string", %{base_query: base_query} do
      assert maybe_filter(base_query, :code, "") == base_query
    end

    test "adds an ilike condition for string field and non-empty value", %{base_query: base_query} do
      query = maybe_filter(base_query, :name, "abc")
      assert %Ecto.Query{wheres: wheres} = query
      assert length(wheres) == 1
      assert hd(wheres).expr |> Macro.to_string() =~ "ilike"
    end

    test "adds an ilike condition for binary field and non-empty value", %{base_query: base_query} do
      # Since :code is string, treat it same as binary here
      query = maybe_filter(base_query, :code, "xyz")
      assert %Ecto.Query{wheres: wheres} = query
      assert length(wheres) == 1
      assert hd(wheres).expr |> Macro.to_string() =~ "ilike"
    end

    test "returns the same query for integer field even with non-empty value", %{
      base_query: base_query
    } do
      query = maybe_filter(base_query, :count, "123")
      assert query == base_query
    end

    test "returns the same query for boolean field even with non-empty value", %{
      base_query: base_query
    } do
      query = maybe_filter(base_query, :active, "true")
      assert query == base_query
    end

    test "returns the same query for unknown field", %{base_query: base_query} do
      query = maybe_filter(base_query, :non_existent_field, "abc")
      assert query == base_query
    end
  end
end
