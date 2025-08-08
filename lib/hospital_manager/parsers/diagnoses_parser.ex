defmodule HospitalManager.Parsers.DiagnosesParser do
  @moduledoc """
  Parses and transforms a Diagnoses XML into a list of %{code, name, entity_level, parent_code} maps.
  Implements the XmlImporterBehaviour.
  """

  @behaviour HospitalManager.Importers.XmlImporterBehaviour
  import SweetXml, except: [parse: 1]
  require Logger

  @doc """
  Parses an XML string, extracts diagnosis information, and transforms it into a list of maps.
  Returns `{:ok, list_of_diagnoses}` on success or `{:error, reason}` on failure.
  """
  @impl true
  @spec parse(String.t()) ::
          {:ok,
           [
             %{
               code: String.t(),
               name: String.t(),
               entity_level: integer() | nil,
               parent_code: String.t() | nil
             }
           ]}
          | {:error, any()}
  def parse(xml) when is_binary(xml) do
    with {:ok, doc} <- do_parse(xml),
         attrs <- extract_diagnoses(doc),
         {:ok, list} <- transform(attrs) do
      {:ok, list}
    else
      {:error, reason} ->
        Logger.error("Failed to parse diagnoses XML: #{inspect(reason)}")
        {:error, reason}
    end
  end

  @doc """
  Stream-parse a large Diagnoses XML file using SweetXml, processing each <Cim10 .../> element.
  Accepts a file path (string) and returns {:ok, list} or {:error, reason}.
  """
  def parse_file(path) when is_binary(path) do
    path
    |> File.read!()
    |> parse()
  end

  defp extract_diagnoses(doc) do
    # Define the spec for extracting diagnosis attributes from XML
    spec = [
      code: ~x"./@code"S,
      name: ~x"./@name"S,
      entityLevel: ~x"./@entityLevel"S,
      parentCode: ~x"./@parentCode"S
    ]

    # XPath for the Cim10 elements from the XML document
    xpath = ~x"//Cim10"l

    # Extract diagnoses using SweetXml
    SweetXml.xpath(doc, xpath, spec)
  end

  defp do_parse(xml) do
    do_parse_safely(xml)
  end

  defp do_parse_safely(xml) do
    parsed =
      try do
        SweetXml.parse(xml, namespace_conformant: true)
      rescue
        e ->
          Logger.error("Error parsing XML: #{inspect(e)}")
          {:error, "Invalid XML: #{inspect(e)}"}
      catch
        :exit, reason -> {:error, reason}
        :throw, reason -> {:error, reason}
      end

    case parsed do
      {:error, _} = err -> err
      doc -> {:ok, doc}
    end
  end

  defp transform(attrs) do
    transformed_list =
      Enum.map(attrs, fn item ->
        %{
          code: item.code,
          name: clean_name(item.name),
          entity_level: convert_entity_level(item.entityLevel),
          parent_code: item.parentCode
        }
      end)

    {:ok, transformed_list}
  end

  defp clean_name(name) do
    # The name may contain commas with additional values that need to be removed
    # Example: "Prezenta de implanturi de radacini dentare si mandibulare,-1,0,0,0,0,0"
    name
    |> String.split(",")
    |> List.first()
    |> String.trim()
  end

  defp convert_entity_level(level_str) when is_binary(level_str) do
    case Integer.parse(level_str) do
      {level, _} -> level
      :error -> nil
    end
  end

  defp convert_entity_level(_), do: nil
end
