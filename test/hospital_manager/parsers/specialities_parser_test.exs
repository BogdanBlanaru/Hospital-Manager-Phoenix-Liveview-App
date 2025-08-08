defmodule HospitalManager.Parsers.SpecialitiesParserTest do
  use ExUnit.Case, async: true

  alias HospitalManager.Parsers.SpecialitiesParser

  @valid_xml """
  <Root>
    <Speciality code=\"01\" name=\"Cardiology\" validFrom=\"2024-01-01\"/>
    <Speciality code=\"02\" name=\"Neurology\" validFrom=\"2024-02-01\"/>
    <Speciality code=\"03\" name=\"Oncology\" validFrom=\"\"/>
  </Root>
  """

  @invalid_xml "<Root><Speciality code='01' name='Cardiology'></Root>"

  test "parses valid XML and returns list of maps" do
    assert {:ok, result} = SpecialitiesParser.parse(@valid_xml)
    assert length(result) == 3

    assert Enum.any?(
             result,
             &(&1.code == "01" and &1.name == "Cardiology" and &1.valid_from == ~D[2024-01-01])
           )

    assert Enum.any?(
             result,
             &(&1.code == "02" and &1.name == "Neurology" and &1.valid_from == ~D[2024-02-01])
           )

    assert Enum.any?(
             result,
             &(&1.code == "03" and &1.name == "Oncology" and is_nil(&1.valid_from))
           )
  end

  test "returns error for invalid XML" do
    assert {:error, _} = SpecialitiesParser.parse(@invalid_xml)
  end

  test "parse_file/1 reads and parses file content" do
    path = Path.join([System.tmp_dir!(), "test_specialities.xml"])
    File.write!(path, @valid_xml)
    assert {:ok, result} = SpecialitiesParser.parse_file(path)
    assert length(result) == 3
    File.rm!(path)
  end
end
