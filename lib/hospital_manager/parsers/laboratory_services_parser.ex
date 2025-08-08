defmodule HospitalManager.Parsers.LaboratoryServicesParser do
  @moduledoc "Parses a Laboratory Services XML and transforms it into a list of maps."

  @behaviour HospitalManager.Importers.XmlImporterBehaviour
  import SweetXml, except: [parse: 1]
  require Logger

  alias HospitalManager.Utils.DataConverter

  defp extract_laboratory_services(doc) do
    xpath = ~x"//*[local-name()='LaboratoriesService']"l

    spec = [
      code: ~x"./@code"S,
      name: ~x"./@name"S,
      highLevel: ~x"./@highLevel"S,
      recByPC: ~x"./@recByPC"S,
      formula: ~x"./@formula"S,
      inClinic: ~x"./@inClinic"S,
      validFrom: ~x"./@validFrom"S,
      validTo: ~x"./@validTo"S,
      serviceType: ~x"./@serviceType"S
    ]

    SweetXml.xpath(doc, xpath, spec)
  end

  @impl true
  @spec parse(String.t()) ::
          {:ok, [%{code: String.t(), name: String.t(), valid_from: Date.t() | nil}]}
          | {:error, any()}
  def parse(xml) when is_binary(xml) do
    with {:ok, doc} <- do_parse(xml),
         attrs_list <- extract_laboratory_services(doc),
         {:ok, services} <- transform(attrs_list) do
      Logger.info("Parsed #{length(services)} laboratory services.")
      {:ok, services}
    else
      {:error, _} = err -> err
    end
  end

  @doc """
  Stream-parse a large Specialities XML file using SweetXml, processing each <Speciality .../> element line by line.
  Accepts a file path (string) and returns {:ok, list} or {:error, reason}.
  """
  def parse_file(path) when is_binary(path) do
    path
    |> File.read!()
    |> parse()
  end

  defp do_parse(xml) do
    do_parse_safely(xml)
  end

  defp do_parse_safely(xml) do
    parsed =
      try do
        SweetXml.parse(xml, namespace_conformant: true)
      rescue
        e -> {:error, Exception.message(e)}
      catch
        :exit, reason -> {:error, reason}
        :throw, reason -> {:error, reason}
      end

    case parsed do
      {:error, _} = err -> err
      parsed when is_tuple(parsed) -> {:ok, parsed}
      _ -> {:error, :invalid_xml}
    end
  end

  defp transform([]), do: {:ok, []}

  defp transform(attrs_list) do
    list =
      Enum.map(attrs_list, fn attr ->
        %{
          code: attr[:code],
          name: attr[:name],
          is_high_level: DataConverter.to_boolean(attr[:highLevel]),
          is_rec_by_pc: DataConverter.to_boolean(attr[:recByPC]),
          has_formula: DataConverter.to_boolean(attr[:formula]),
          is_in_clinic: DataConverter.to_boolean(attr[:inClinic]),
          valid_from: DataConverter.to_date(attr[:validFrom]),
          valid_to: DataConverter.to_date(attr[:validTo]),
          service_type: DataConverter.to_integer(attr[:serviceType])
        }
      end)

    {:ok, list}
  end
end
