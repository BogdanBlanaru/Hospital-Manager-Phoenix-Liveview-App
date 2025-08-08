defmodule HospitalManager.UserUtilsTest do
  use ExUnit.Case, async: true

  alias HospitalManager.Constants
  alias HospitalManager.Utils.UserUtils

  describe "extract_gender_from_pid/1" do
    test "returns male gender when pid starts with 1" do
      assert UserUtils.extract_gender_from_pid("1XYZ") == Constants.get_male_gender()
    end

    test "returns male gender when pid starts with 3" do
      assert UserUtils.extract_gender_from_pid("3XYZ") == Constants.get_male_gender()
    end

    test "returns male gender when pid starts with 5" do
      assert UserUtils.extract_gender_from_pid("5XYZ") == Constants.get_male_gender()
    end

    test "returns female gender when pid starts with 2" do
      assert UserUtils.extract_gender_from_pid("2XYZ") == Constants.get_female_gender()
    end

    test "returns female gender when pid starts with 4" do
      assert UserUtils.extract_gender_from_pid("4XYZ") == Constants.get_female_gender()
    end

    test "returns female gender when pid starts with 6" do
      assert UserUtils.extract_gender_from_pid("6XYZ") == Constants.get_female_gender()
    end

    test "returns nil when pid starts with unrecognized digit" do
      assert UserUtils.extract_gender_from_pid("9XYZ") == nil
    end

    test "returns nil when passed an empty string" do
      assert UserUtils.extract_gender_from_pid("") == nil
    end

    test "returns nil for non-binary argument" do
      assert UserUtils.extract_gender_from_pid(123) == nil
    end
  end

  describe "get_gender/1" do
    test "returns Male when input is M" do
      assert UserUtils.get_gender("M") == "Male"
    end

    test "returns Female when input is F" do
      assert UserUtils.get_gender("F") == "Female"
    end

    test "returns nil for unrecognized arguments" do
      assert UserUtils.get_gender("X") == nil
      assert UserUtils.get_gender("") == nil
      assert UserUtils.get_gender(nil) == nil
      assert UserUtils.get_gender(123) == nil
    end
  end
end
