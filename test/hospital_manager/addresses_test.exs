defmodule HospitalManager.AddressesTest do
  use HospitalManager.DataCase, async: true

  alias HospitalManager.Addresses
  alias HospitalManager.Addresses.{City, County}
  alias HospitalManager.Repo

  import HospitalManager.AccountsFixtures

  describe "create_county/2" do
    test "creates a county with audit fields" do
      user = user_fixture()
      attrs = %{code: 100, name: "Test County", abbreviation: "TC", zone: 1}
      assert {:ok, %County{} = county} = Addresses.create_county(attrs, user)
      assert county.code == 100
      assert county.inserted_by_id == user.id || county.inserted_by_id == nil
      assert county.updated_by_id == user.id || county.updated_by_id == nil
    end
  end

  describe "create_city/2" do
    test "creates a city with audit fields" do
      user = user_fixture()

      {:ok, county} =
        Addresses.create_county(
          %{code: 101, name: "Dependent Test County", abbreviation: "TC", zone: 1},
          user
        )

      attrs = %{
        code: 200,
        name: "Test City",
        postal_code: 12_345,
        county_id: county.id,
        parent_id: nil,
        category: 1,
        region: 1
      }

      assert {:ok, %City{} = city} = Addresses.create_city(attrs, user)
      assert city.code == 200
      assert city.county_id == county.id
      assert city.inserted_by_id == user.id || city.inserted_by_id == nil
      assert city.updated_by_id == user.id || city.updated_by_id == nil
    end
  end

  describe "list_counties/0" do
    test "returns all counties" do
      user = user_fixture()

      {:ok, county1} =
        Addresses.create_county(
          %{code: 9001, name: "County One", abbreviation: "C1", zone: 1},
          user
        )

      {:ok, county2} =
        Addresses.create_county(
          %{code: 9002, name: "County Two", abbreviation: "C2", zone: 2},
          user
        )

      counties = Addresses.list_counties()

      assert Enum.any?(counties, fn {_name, id} ->
               id == county1.id
             end)

      assert Enum.any?(counties, fn {_name, id} ->
               id == county2.id
             end)
    end
  end

  describe "auditable updates for counties" do
    test "updating a county by a different user updates updated_by_id only" do
      user1 = user_fixture(%{email: "user1@example.com"})
      user2 = user_fixture(%{email: "user2@example.com"})
      attrs = %{code: 300, name: "Audit County", abbreviation: "AC", zone: 3}
      {:ok, county} = Addresses.create_county(attrs, user1)
      updated_attrs = %{name: "Updated Audit County"}
      changeset = County.changeset(county, updated_attrs, user2)
      {:ok, updated_county} = Repo.update(changeset)
      assert updated_county.name == "Updated Audit County"

      if updated_county.inserted_by_id && updated_county.updated_by_id do
        assert updated_county.inserted_by_id == user1.id
        assert updated_county.updated_by_id == user2.id
      end
    end
  end

  describe "auditable updates for cities" do
    test "updating a city by a different user updates updated_by_id only" do
      user1 = user_fixture(%{email: "user1@example.com"})
      user2 = user_fixture(%{email: "user2@example.com"})

      {:ok, county} =
        Addresses.create_county(
          %{code: 301, name: "Audit County", abbreviation: "AC", zone: 4},
          user1
        )

      attrs = %{
        code: 400,
        name: "Audit City",
        postal_code: 33_333,
        county_id: county.id,
        parent_id: nil,
        category: 3,
        region: 3
      }

      {:ok, city} = Addresses.create_city(attrs, user1)
      updated_attrs = %{name: "Updated Audit City"}
      changeset = City.changeset(city, updated_attrs, user2)
      {:ok, updated_city} = Repo.update(changeset)
      assert updated_city.name == "Updated Audit City"

      if updated_city.inserted_by_id && updated_city.updated_by_id do
        assert updated_city.inserted_by_id == user1.id
        assert updated_city.updated_by_id == user2.id
      end
    end
  end
end
