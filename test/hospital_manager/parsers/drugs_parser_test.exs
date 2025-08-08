defmodule HospitalManager.Parsers.DrugsParserTest do
  use HospitalManager.DataCase, async: true

  alias HospitalManager.Parsers.DrugsParser
  alias HospitalManager.Utils.DataConverter

  describe "parse/1" do
    test "correctly parses and transforms a valid XML string" do
      xml_content = """
      <Catalogues>
        <Drugs>
          <Drug code="W12345" name="TestDrug" pricePerPackage="123.45" validFrom="2024-01-15" isNarcotic="1" />
          <Drug code="W67890" name="AnotherDrug" pricePerPackage="50" validFrom="2024-02-20" isNarcotic="0" />
        </Drugs>
      </Catalogues>
      """

      expected = [
        %{
          active_substance: "",
          atc_code: "",
          code: "W12345",
          company: "",
          concentration: "",
          country: "",
          has_bio_equiv: DataConverter.to_boolean(nil),
          is_brand: DataConverter.to_boolean(nil),
          is_fractional: DataConverter.to_boolean(nil),
          is_narcotic: DataConverter.to_boolean("1"),
          is_special: DataConverter.to_boolean(nil),
          name: "TestDrug",
          pharmaceutical_form: "",
          presentation_mode: "",
          price_per_package: DataConverter.to_decimal("123.45"),
          prescription_mode: "",
          qty_per_package: DataConverter.to_integer(nil),
          valid_from: DataConverter.to_date("2024-01-15"),
          wholesale_price_per_package: DataConverter.to_decimal(nil)
        },
        %{
          active_substance: "",
          atc_code: "",
          code: "W67890",
          company: "",
          concentration: "",
          country: "",
          has_bio_equiv: DataConverter.to_boolean(nil),
          is_brand: DataConverter.to_boolean(nil),
          is_fractional: DataConverter.to_boolean(nil),
          is_narcotic: DataConverter.to_boolean("0"),
          is_special: DataConverter.to_boolean(nil),
          name: "AnotherDrug",
          pharmaceutical_form: "",
          presentation_mode: "",
          price_per_package: DataConverter.to_decimal("50"),
          prescription_mode: "",
          qty_per_package: DataConverter.to_integer(nil),
          valid_from: DataConverter.to_date("2024-02-20"),
          wholesale_price_per_package: DataConverter.to_decimal(nil)
        }
      ]

      assert {:ok, parsed_drugs} = DrugsParser.parse(xml_content)
      assert expected == parsed_drugs
    end

    @tag :capture_log
    test "returns an empty list when XML contains no Drug elements" do
      empty_xml = "<Catalogues><Drugs></Drugs></Catalogues>"
      assert {:ok, []} = DrugsParser.parse(empty_xml)
    end
  end
end
