defmodule HospitalManager.Utils.DataConverterTest do
  use HospitalManager.DataCase, async: true

  alias HospitalManager.Utils.DataConverter

  describe "to_boolean/1" do
    test "returns true for truthy string values" do
      assert DataConverter.to_boolean("1") == true
      assert DataConverter.to_boolean("true") == true
    end

    test "returns false for falsy string values" do
      assert DataConverter.to_boolean("0") == false
      assert DataConverter.to_boolean("false") == false
    end

    test "returns false for nils and empty strings" do
      assert DataConverter.to_boolean("") == false
      assert DataConverter.to_boolean(nil) == false
    end

    test "returns the boolean itself if a boolean is passed" do
      assert DataConverter.to_boolean(true) == true
      assert DataConverter.to_boolean(false) == false
    end

    test "returns false for any other value" do
      assert DataConverter.to_boolean("any other string") == false
      assert DataConverter.to_boolean(123) == false
      assert DataConverter.to_boolean(%{}) == false
    end
  end

  describe "to_integer/1" do
    test "correctly converts a valid integer string" do
      assert DataConverter.to_integer("123") == 123
      assert DataConverter.to_integer("  456  ") == 456
      assert DataConverter.to_integer("-78") == -78
    end

    test "returns nil for an invalid integer string" do
      assert DataConverter.to_integer("abc") == nil
      assert DataConverter.to_integer("12.34") == nil
    end

    test "returns nil for empty string or nil input" do
      assert DataConverter.to_integer("") == nil
      assert DataConverter.to_integer(nil) == nil
    end

    test "returns the integer itself if an integer is passed" do
      assert DataConverter.to_integer(999) == 999
    end
  end

  describe "to_decimal/1" do
    test "correctly converts a valid decimal string" do
      assert Decimal.equal?(Decimal.new("123.45"), DataConverter.to_decimal("123.45"))
      assert Decimal.equal?(Decimal.new("50"), DataConverter.to_decimal("50"))
    end

    test "returns nil for an invalid decimal string" do
      assert DataConverter.to_decimal("invalid") == nil
      # Comma is invalid for Decimal.new
      assert DataConverter.to_decimal("1,234.56") == nil
    end

    test "returns nil for empty string or nil input" do
      assert DataConverter.to_decimal("") == nil
      assert DataConverter.to_decimal(nil) == nil
    end

    test "returns the decimal itself if a Decimal struct is passed" do
      decimal = Decimal.new("99.9")
      assert DataConverter.to_decimal(decimal) == decimal
    end
  end

  describe "to_date/1" do
    test "correctly converts a valid ISO 8601 string" do
      assert DataConverter.to_date("2024-05-20") == ~D[2024-05-20]
      assert DataConverter.to_date(" 2023-01-01 ") == ~D[2023-01-01]
    end

    test "returns nil for an invalid date string" do
      assert DataConverter.to_date("not-a-date") == nil
      # Not ISO 8601 format
      assert DataConverter.to_date("20-05-2024") == nil
    end

    test "returns nil for empty string or nil input" do
      assert DataConverter.to_date("") == nil
      assert DataConverter.to_date(nil) == nil
    end

    test "returns the date itself if a Date struct is passed" do
      date = ~D[2025-10-10]
      assert DataConverter.to_date(date) == date
    end
  end
end
