defmodule HospitalManager.Parsers.DrugsParser do
  @moduledoc """
  Handles parsing and transformation of drug nomenclature data from XML files.
  """
  import SweetXml
  require Logger

  alias HospitalManager.Utils.DataConverter

  @doc """
  Parses an XML string, extracts drug information, and transforms it into a list of maps.
  Returns `{:ok, list_of_drugs}` on success or `{:error, reason}` on failure.
  """
  def parse(xml_content_string) do
    with {:ok, parsed_xml} <- do_parse_xml(xml_content_string),
         drug_item_spec_keyword = drug_item_spec(),
         xpath_for_drug_list = xpath_for_drug_list(),
         drugs_data_from_xml <-
           SweetXml.xpath(parsed_xml, xpath_for_drug_list, drug_item_spec_keyword),
         {:ok, transformed_drugs} <- do_transform_drugs(drugs_data_from_xml) do
      Logger.info("DrugsParser.parse: Processed #{Enum.count(transformed_drugs)} drugs.")
      {:ok, transformed_drugs}
    else
      {:error, reason} ->
        {:error, "XML parsing/transformation failed: #{inspect(reason)}"}

      other_error ->
        {:error,
         "XML parsing/transformation failed with unexpected error: #{inspect(other_error)}"}
    end
  end

  defp do_parse_xml(xml_content_string) do
    {:ok, SweetXml.parse(xml_content_string, namespace_conformant: true)}
  end

  defp drug_item_spec do
    [
      code: ~x"./@code"so,
      name: ~x"./@name"so,
      presentationMode: ~x"./@presentationMode"so,
      isNarcotic: ~x"./@isNarcotic"so,
      isFractional: ~x"./@isFractional"so,
      isSpecial: ~x"./@isSpecial"so,
      isBrand: ~x"./@isBrand"so,
      hasBioEchiv: ~x"./@hasBioEchiv"so,
      qtyPerPackage: ~x"./@qtyPerPackage"so,
      pricePerPackage: ~x"./@pricePerPackage"so,
      wholeSalePricePerPackage: ~x"./@wholeSalePricePerPackage"so,
      prescriptionMode: ~x"./@prescriptionMode"so,
      validFrom: ~x"./@validFrom"so,
      activeSubstance: ~x"./@activeSubstance"so,
      concentration: ~x"./@concentration"so,
      pharmaceuticalForm: ~x"./@pharmaceuticalForm"so,
      company: ~x"./@company"so,
      country: ~x"./@country"so,
      atc: ~x"./@atc"so
    ]
  end

  defp xpath_for_drug_list do
    ~x"/*[local-name()='Catalogues']/*[local-name()='Drugs']/*[local-name()='Drug']"l
  end

  defp do_transform_drugs([]) do
    Logger.info("DrugsParser.parse: No <Drug> elements found in the XML content.")
    {:ok, []}
  end

  defp do_transform_drugs(drugs_data_from_xml) do
    transformed = Enum.map(drugs_data_from_xml, &transform_drug_map/1)
    {:ok, transformed}
  end

  defp transform_drug_map(drug_attrs_xml) do
    %{
      code: Map.get(drug_attrs_xml, :code),
      name: Map.get(drug_attrs_xml, :name),
      presentation_mode: Map.get(drug_attrs_xml, :presentationMode),
      is_narcotic: DataConverter.to_boolean(Map.get(drug_attrs_xml, :isNarcotic)),
      is_fractional: DataConverter.to_boolean(Map.get(drug_attrs_xml, :isFractional)),
      is_special: DataConverter.to_boolean(Map.get(drug_attrs_xml, :isSpecial)),
      is_brand: DataConverter.to_boolean(Map.get(drug_attrs_xml, :isBrand)),
      has_bio_equiv: DataConverter.to_boolean(Map.get(drug_attrs_xml, :hasBioEchiv)),
      qty_per_package: DataConverter.to_integer(Map.get(drug_attrs_xml, :qtyPerPackage)),
      price_per_package: DataConverter.to_decimal(Map.get(drug_attrs_xml, :pricePerPackage)),
      wholesale_price_per_package:
        DataConverter.to_decimal(Map.get(drug_attrs_xml, :wholeSalePricePerPackage)),
      prescription_mode: Map.get(drug_attrs_xml, :prescriptionMode),
      valid_from: DataConverter.to_date(Map.get(drug_attrs_xml, :validFrom)),
      active_substance: Map.get(drug_attrs_xml, :activeSubstance),
      concentration: Map.get(drug_attrs_xml, :concentration),
      pharmaceutical_form: Map.get(drug_attrs_xml, :pharmaceuticalForm),
      company: Map.get(drug_attrs_xml, :company),
      country: Map.get(drug_attrs_xml, :country),
      atc_code: Map.get(drug_attrs_xml, :atc)
    }
  end
end
