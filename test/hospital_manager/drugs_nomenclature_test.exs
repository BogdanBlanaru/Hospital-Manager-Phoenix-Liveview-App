defmodule HospitalManager.DrugsNomenclatureTest do
  use HospitalManager.DataCase, async: true

  alias HospitalManager.AccountsFixtures
  alias HospitalManager.DrugsNomenclature
  alias HospitalManager.Nomenclatures.Drug
  alias HospitalManager.Repo

  defp drug_fixture(attrs \\ %{}) do
    user = AccountsFixtures.user_fixture()

    base_attrs = %{
      code: "FIX" <> Ecto.UUID.generate(),
      name: "Zetrix",
      active_substance: "Zetrasubstance",
      pharmaceutical_form: "CAPSULES",
      atc_code: "Z01ZZ",
      valid_from: ~D[2024-01-01]
    }

    final_attrs = Map.merge(base_attrs, attrs)

    {:ok, drug} =
      %Drug{}
      |> DrugsNomenclature.change_drug(final_attrs, user)
      |> Repo.insert()

    drug
  end

  describe "upsert_drugs/1" do
    @tag :capture_log
    test "successfully inserts a list of new drugs" do
      drug_maps = [
        %{
          code: "UP001",
          name: "Upsertin",
          active_substance: "Upsertinol",
          price_per_package: Decimal.new("10.0"),
          valid_from: ~D[2024-01-01],
          pharmaceutical_form: "INJECTION",
          atc_code: "U01UU"
        }
      ]

      {:ok, count, errors} = DrugsNomenclature.upsert_drugs(drug_maps)
      assert count == 1
      assert errors == []
      assert Repo.get_by(Drug, code: "UP001") != nil
    end

    @tag :capture_log
    test "successfully updates a list of existing drugs" do
      drug_fixture(%{code: "UP002", name: "Original Name"})

      updated_drug_maps = [
        %{
          code: "UP002",
          name: "Updated Name",
          active_substance: "Upsertinol",
          price_per_package: Decimal.new("20.0"),
          valid_from: ~D[2024-01-01],
          pharmaceutical_form: "INJECTION",
          atc_code: "U01UU"
        }
      ]

      {:ok, count, errors} = DrugsNomenclature.upsert_drugs(updated_drug_maps)
      assert count == 1
      assert errors == []
      updated_drug = Repo.get_by(Drug, code: "UP002")
      assert updated_drug.name == "Updated Name"
      assert Decimal.equal?(updated_drug.price_per_package, Decimal.new("20.0"))
    end
  end

  describe "database operations" do
    setup do
      drug = drug_fixture()
      {:ok, drug: drug}
    end

    test "list_drugs/1 returns a paginated list of drugs", %{drug: drug} do
      page = DrugsNomenclature.list_drugs()
      assert %Scrivener.Page{} = page
      assert length(page.entries) == 1
      [result | _] = page.entries
      assert result.code == drug.code
    end

    test "list_drugs/1 filters by code", %{drug: drug} do
      page = DrugsNomenclature.list_drugs(%{"search_code" => drug.code})
      assert length(page.entries) == 1
      assert hd(page.entries).code == drug.code
    end

    test "list_drugs/1 filters by name", %{drug: drug} do
      page = DrugsNomenclature.list_drugs(%{"search_name" => "Zetrix"})
      assert length(page.entries) == 1
      assert hd(page.entries).name == drug.name
    end

    test "list_drugs/1 returns empty list for non-matching filter" do
      page = DrugsNomenclature.list_drugs(%{"search_name" => "NonExistent"})
      assert Enum.empty?(page.entries)
    end

    test "get_drug/1 retrieves a drug by its ID", %{drug: drug} do
      fetched_drug = DrugsNomenclature.get_drug(drug.id)
      assert fetched_drug.id == drug.id
    end

    test "get_drug_by_code/1 retrieves a drug by its code", %{drug: drug} do
      fetched_drug = DrugsNomenclature.get_drug_by_code(drug.code)
      assert fetched_drug.code == drug.code
    end

    test "create_drug/1 with valid attributes" do
      user = AccountsFixtures.user_fixture()

      valid_attrs = %{
        code: "NEW001",
        name: "Novadex",
        active_substance: "Novalin",
        pharmaceutical_form: "OINTMENT",
        atc_code: "N01NN",
        valid_from: ~D[2025-01-01]
      }

      {:ok, %Drug{} = drug} = DrugsNomenclature.create_drug(valid_attrs, user)
      assert drug.code == "NEW001"
    end

    test "create_drug/1 with invalid attributes" do
      user = AccountsFixtures.user_fixture()
      invalid_attrs = %{name: "Incomplete Drug"}
      {:error, changeset} = DrugsNomenclature.create_drug(invalid_attrs, user)
      assert %Ecto.Changeset{} = changeset
      assert changeset.errors[:code]
    end

    test "update_drug/2 changes drug attributes", %{drug: drug} do
      user = AccountsFixtures.user_fixture()
      update_attrs = %{name: "Zetrix Updated", company: "NewPharma"}
      {:ok, %Drug{} = updated_drug} = DrugsNomenclature.update_drug(drug, update_attrs, user)
      assert updated_drug.code == drug.code
      assert updated_drug.name == "Zetrix Updated"
    end
  end
end
