defmodule HospitalManagerWeb.Live.PharmacyInventoryLiveTest do
  use HospitalManagerWeb.ConnCase, async: false

  import Phoenix.LiveViewTest
  import HospitalManager.AccountsFixtures

  alias HospitalManager.DrugsNomenclature
  alias HospitalManager.Pharmacy
  alias HospitalManager.Pharmacy.InventoryItem
  alias HospitalManager.Utils.LiveViewHelpers
  alias HospitalManagerWeb.Live.Components.ModalFormComponent

  defp item_with_drug_attrs_fixture(attrs \\ %{}) do
    drug_attrs =
      %{
        drug_code: "DRG-MOCK-#{:rand.uniform(999)}",
        drug_name: "Mock Drug",
        drug_concentration: "200mg"
      }
      |> Map.merge(attrs[:drug] || %{})

    item_attrs =
      %{
        id: :rand.uniform(1_000_000),
        lot_number: "MOCK-LOT-#{:rand.uniform(999)}",
        quantity: 100,
        store: "Mock Store",
        inserted_by: nil,
        updated_by: nil
      }
      |> Map.merge(attrs[:item] || %{})
      |> Map.merge(drug_attrs)

    struct(InventoryItem, item_attrs)
  end

  defp admin_user_fixture(attrs \\ %{}) do
    user_attrs = Map.merge(%{role: "admin"}, attrs)
    user_fixture(user_attrs)
  end

  setup do
    user = admin_user_fixture()
    conn = log_in_user(build_conn(), user)

    on_exit(fn ->
      try do
        :meck.unload()
      catch
        :error, {:not_mocked, _} -> :ok
      end
    end)

    :ok = :meck.new(Pharmacy, [:passthrough])
    :ok = :meck.new(DrugsNomenclature, [:passthrough])

    {:ok, conn: conn}
  end

  describe "Index Rendering and Searching" do
    test "mounts and lists inventory items", %{conn: conn} do
      item = item_with_drug_attrs_fixture()

      :meck.expect(Pharmacy, :list_inventory_items, 1, fn _ ->
        %Scrivener.Page{
          entries: [item],
          page_number: 1,
          page_size: 15,
          total_entries: 1,
          total_pages: 1
        }
      end)

      {:ok, _view, html} = live(conn, ~p"/backoffice/pharmacy/inventory")
      assert html =~ "Pharmacy Inventory"
      assert html =~ item.drug_name
      assert html =~ item.lot_number
    end

    test "searches for an inventory item by lot", %{conn: conn} do
      :meck.expect(Pharmacy, :list_inventory_items, 1, fn _ ->
        %Scrivener.Page{
          entries: [],
          page_number: 1,
          page_size: 15,
          total_entries: 0,
          total_pages: 0
        }
      end)

      {:ok, view, _html} = live(conn, ~p"/backoffice/pharmacy/inventory")

      :meck.expect(Pharmacy, :list_inventory_items, 1, fn params ->
        assert params["search_lot"] == "ABC-123"

        %Scrivener.Page{
          entries: [],
          page_number: 1,
          page_size: 15,
          total_entries: 0,
          total_pages: 0
        }
      end)

      form = element(view, "#search-inventory-form")
      render_submit(form, %{"search" => %{"search_lot" => "ABC-123"}})
      assert :meck.validate(Pharmacy)
    end
  end

  describe "Modal and Form Component Interactions" do
    test "opens edit modal with correct data", %{conn: conn} do
      item_to_edit = item_with_drug_attrs_fixture()
      encrypted_id = LiveViewHelpers.encrypt_id(item_to_edit.id)
      item_id = item_to_edit.id

      :meck.expect(Pharmacy, :list_inventory_items, 1, fn _ ->
        %Scrivener.Page{
          entries: [],
          page_number: 1,
          page_size: 15,
          total_entries: 0,
          total_pages: 0
        }
      end)

      :meck.expect(Pharmacy, :get_inventory_item, 1, fn ^item_id -> item_to_edit end)

      {:ok, view, _html} =
        live(conn, ~p"/backoffice/pharmacy/inventory?action=edit&id=#{encrypted_id}")

      assert has_element?(view, "#inventory-item-modal")
      assert render(view) =~ "Edit Inventory Item"
      assert render(view) =~ item_to_edit.lot_number
      assert :meck.validate(Pharmacy)
    end

    test "refreshes the list when form component saves", %{conn: conn} do
      :meck.expect(Pharmacy, :list_inventory_items, 1, fn _ ->
        %Scrivener.Page{
          entries: [],
          page_number: 1,
          page_size: 15,
          total_entries: 0,
          total_pages: 0
        }
      end)

      {:ok, view, html} = live(conn, ~p"/backoffice/pharmacy/inventory")
      refute html =~ "A Freshly Saved Item"

      saved_item = item_with_drug_attrs_fixture(%{item: %{lot_number: "A Freshly Saved Item"}})

      :meck.expect(Pharmacy, :list_inventory_items, 1, fn _ ->
        %Scrivener.Page{
          entries: [saved_item],
          page_number: 1,
          page_size: 15,
          total_entries: 1,
          total_pages: 1
        }
      end)

      send(view.pid, {ModalFormComponent, {:saved, saved_item}})

      assert render(view) =~ "A Freshly Saved Item"
      assert :meck.validate(Pharmacy)
    end
  end
end
