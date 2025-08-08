defmodule HospitalManager.SpecialitiesNomenclatureTest do
  use HospitalManager.DataCase

  alias HospitalManager.Parsers.SpecialitiesParser
  alias HospitalManager.SpecialitiesNomenclature

  @xml """
  <Specialities>
    <Speciality code="TEST1" name="Test Speciality 1" validFrom="2020-01-01"/>
    <Speciality code="TEST2" name="Test Speciality 2" validFrom="2021-01-01"/>
  </Specialities>
  """

  @valid_speciality %{code: "01", name: "Cardiology", valid_from: ~D[2024-01-01]}
  @valid_speciality2 %{code: "02", name: "Neurology", valid_from: ~D[2024-02-01]}

  test "imports specialities from XML and upserts them" do
    {:ok, list} = SpecialitiesParser.parse(@xml)
    {:ok, count, errors} = SpecialitiesNomenclature.upsert_specialities(list)
    assert count == 2
    assert errors == []
    s1 = SpecialitiesNomenclature.list_specialities(%{"search_code" => "TEST1"})
    s2 = SpecialitiesNomenclature.list_specialities(%{"search_code" => "TEST2"})
    assert Enum.any?(s1.entries, &(&1.name == "Test Speciality 1"))
    assert Enum.any?(s2.entries, &(&1.name == "Test Speciality 2"))
  end

  test "upsert_specialities/1 inserts new specialities" do
    result = SpecialitiesNomenclature.upsert_specialities([@valid_speciality, @valid_speciality2])
    assert {:ok, count, _} = result
    assert count >= 2
  end

  test "upsert_specialities/1 updates existing specialities" do
    SpecialitiesNomenclature.upsert_specialities([@valid_speciality])
    updated = Map.put(@valid_speciality, :name, "Cardiology Updated")
    result = SpecialitiesNomenclature.upsert_specialities([updated])
    assert {:ok, count, _} = result
    assert count >= 1
  end

  test "list_specialities/1 returns paginated results" do
    SpecialitiesNomenclature.upsert_specialities([@valid_speciality, @valid_speciality2])
    page = SpecialitiesNomenclature.list_specialities(%{"page" => "1", "page_size" => "10"})
    assert is_map(page)
    assert is_list(page.entries)
    assert Enum.any?(page.entries, &(&1.code == "01"))
  end

  test "get_speciality_by_id/1 returns a speciality or nil" do
    SpecialitiesNomenclature.upsert_specialities([@valid_speciality])
    page = SpecialitiesNomenclature.list_specialities(%{"page" => "1", "page_size" => "10"})
    [first | _] = page.entries
    found = SpecialitiesNomenclature.get_speciality_by_id(first.id)
    assert found.code == @valid_speciality.code
    assert is_nil(SpecialitiesNomenclature.get_speciality_by_id(-1))
  end
end
