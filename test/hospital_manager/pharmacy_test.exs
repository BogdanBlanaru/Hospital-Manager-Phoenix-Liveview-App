defmodule HospitalManager.PharmacyTest do
  use HospitalManager.DataCase, async: true

  alias Ecto.Changeset
  alias HospitalManager.DrugsNomenclature
  alias HospitalManager.Pharmacy
  alias HospitalManager.Pharmacy.InventoryItem

  defp drug_fixture(attrs \\ %{}) do
    base_attrs = %{
      code: "DRG-TEST-#{:rand.uniform(1_000_000)}",
      name: "Test Drug",
      active_substance: "Testium",
      concentration: "100mg",
      pharmaceutical_form: "Tablet",
      atc_code: "A01AB",
      price_per_package: Decimal.new("10.00"),
      valid_from: ~D[2024-01-01]
    }

    user = HospitalManager.AccountsFixtures.user_fixture()

    {:ok, drug} = Map.merge(base_attrs, attrs) |> DrugsNomenclature.create_drug(user)
    drug
  end

  defp inventory_item_fixture(attrs \\ %{}) do
    drug_attrs = Map.get(attrs, :drug_attrs, %{})
    drug = drug_fixture(drug_attrs)

    base_attrs = %{
      drug_code: drug.code,
      drug_name: drug.name,
      drug_concentration: drug.concentration,
      lot_number: "LOT-TEST-#{:rand.uniform(1_000_000)}",
      quantity: 100,
      store: "Pharmacy",
      unit_of_measure: "PCS",
      expiration_date: ~D[2026-01-01],
      unit_price: Decimal.new("19.99")
    }

    attrs_to_merge = Map.drop(attrs, [:drug_attrs])
    final_attrs = Map.merge(base_attrs, attrs_to_merge)

    {:ok, item} = Pharmacy.create_inventory_item(final_attrs)
    item
  end

  describe "CRUD operations" do
    setup do
      {:ok, item: inventory_item_fixture()}
    end

    test "get_inventory_item/1 returns an item", %{item: item} do
      fetched_item = Pharmacy.get_inventory_item(item.id)

      assert fetched_item.id == item.id
      assert fetched_item.drug_code == item.drug_code
      assert fetched_item.drug_name == item.drug_name
    end

    test "create_inventory_item/1 with valid data" do
      drug = drug_fixture()

      valid_attrs = %{
        drug_code: drug.code,
        drug_name: drug.name,
        drug_concentration: drug.concentration,
        lot_number: "VALID-LOT",
        quantity: 50,
        store: "Main Warehouse",
        unit_of_measure: "VIAL",
        expiration_date: ~D[2027-01-01],
        unit_price: Decimal.new("55.00")
      }

      assert {:ok, %InventoryItem{}} = Pharmacy.create_inventory_item(valid_attrs)
    end

    test "create_inventory_item/1 with invalid data returns an error changeset" do
      assert {:error, %Changeset{}} = Pharmacy.create_inventory_item(%{quantity: 100})
    end

    test "update_inventory_item/2 changes item attributes", %{item: item} do
      {:ok, updated_item} = Pharmacy.update_inventory_item(item, %{quantity: 999})
      assert updated_item.quantity == 999
    end

    test "update_inventory_item/2 with invalid data returns an error changeset", %{item: item} do
      assert {:error, %Changeset{}} = Pharmacy.update_inventory_item(item, %{quantity: -10})
    end

    test "change_inventory_item/2 returns a changeset", %{item: item} do
      assert %Changeset{} = Pharmacy.change_inventory_item(item)
    end
  end

  describe "list_inventory_items/1" do
    test "returns a paginated list of all items" do
      inventory_item_fixture()
      inventory_item_fixture()

      page = Pharmacy.list_inventory_items()
      assert %Scrivener.Page{} = page
      assert length(page.entries) == 2
    end

    test "filters by lot number" do
      item_to_find = inventory_item_fixture(%{lot_number: "FIND-ME"})
      inventory_item_fixture(%{lot_number: "IGNORE-ME"})

      page = Pharmacy.list_inventory_items(%{"search_lot" => "FIND-ME"})
      assert length(page.entries) == 1
      assert hd(page.entries).id == item_to_find.id
    end

    test "filters by drug name" do
      item_to_find = inventory_item_fixture(%{drug_name: "Aspirin"})
      inventory_item_fixture(%{drug_name: "Ibuprofen"})

      page = Pharmacy.list_inventory_items(%{"search_drug_name" => "Aspirin"})
      assert length(page.entries) == 1
      assert hd(page.entries).id == item_to_find.id
    end

    test "filters by drug code" do
      item_to_find = inventory_item_fixture(%{drug_code: "XYZ-123"})
      inventory_item_fixture(%{drug_code: "ABC-789"})

      page = Pharmacy.list_inventory_items(%{"search_drug_code" => "XYZ"})
      assert length(page.entries) == 1
      assert hd(page.entries).id == item_to_find.id
    end

    test "filters by drug concentration" do
      item_to_find = inventory_item_fixture(%{drug_concentration: "50mg"})
      inventory_item_fixture(%{drug_concentration: "100mg"})

      page = Pharmacy.list_inventory_items(%{"search_drug_concentration" => "50mg"})
      assert length(page.entries) == 1
      assert hd(page.entries).id == item_to_find.id
    end

    test "sorts by item quantity" do
      item1 = inventory_item_fixture(%{quantity: 10})
      item2 = inventory_item_fixture(%{quantity: 100})

      page_asc =
        Pharmacy.list_inventory_items(%{"sort_by" => "quantity", "sort_direction" => "asc"})

      assert Enum.map(page_asc.entries, & &1.id) == [item1.id, item2.id]

      page_desc =
        Pharmacy.list_inventory_items(%{"sort_by" => "quantity", "sort_direction" => "desc"})

      assert Enum.map(page_desc.entries, & &1.id) == [item2.id, item1.id]
    end

    test "sorts by drug name" do
      item1 = inventory_item_fixture(%{drug_name: "A-Drug"})
      item2 = inventory_item_fixture(%{drug_name: "Z-Drug"})

      page_asc =
        Pharmacy.list_inventory_items(%{"sort_by" => "drug_name", "sort_direction" => "asc"})

      assert Enum.map(page_asc.entries, & &1.id) == [item1.id, item2.id]

      page_desc =
        Pharmacy.list_inventory_items(%{"sort_by" => "drug_name", "sort_direction" => "desc"})

      assert Enum.map(page_desc.entries, & &1.id) == [item2.id, item1.id]
    end

    test "handles pagination correctly" do
      for _ <- 1..6, do: inventory_item_fixture()

      page1 = Pharmacy.list_inventory_items(%{"page_size" => 5})
      assert page1.total_pages == 2
      assert length(page1.entries) == 5

      page2 = Pharmacy.list_inventory_items(%{"page_size" => 5, "page" => 2})
      assert length(page2.entries) == 1
    end
  end
end
