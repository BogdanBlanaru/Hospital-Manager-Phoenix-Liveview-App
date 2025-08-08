defmodule HospitalManager.Parsers.MedicalDoctorsParser do
  @moduledoc """
  Parses and transforms a Doctors XML into a list of %{code, full_name, stencil, valid_from} maps.
  Implements the XmlImporterBehaviour.
  """

  @behaviour HospitalManager.Importers.XmlImporterBehaviour
  import SweetXml, except: [parse: 1]
  require Logger
  alias HospitalManager.Utils.DataConverter

  defp extract_doctors(doc) do
    spec = [
      full_name: ~x"./@name"S,
      stencil: ~x"./@stencil"S,
      valid_from: ~x"./@validFrom"S
    ]

    xpath = ~x"//Physician"l
    SweetXml.xpath(doc, xpath, spec)
  end

  @impl true
  @spec parse(String.t()) ::
          {:ok,
           [
             %{
               full_name: String.t(),
               stencil: String.t(),
               valid_from: Date.t() | nil
             }
           ]}
          | {:error, any()}
  def parse(xml) when is_binary(xml) do
    with {:ok, doc} <- do_parse(xml),
         attrs <- extract_doctors(doc),
         {:ok, list} <- transform(attrs) do
      Logger.info("Parsed #{length(list)} doctors.")
      {:ok, list}
    else
      {:error, _} = err -> err
    end
  end

  @doc """
  Stream-parse a large Doctors XML file using SweetXml, processing each <Doctor .../> element line by line.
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
      doc -> {:ok, doc}
    end
  end

  defp transform(attrs) do
    list =
      Enum.map(attrs, fn attr ->
        %{
          full_name: attr[:full_name],
          stencil: attr[:stencil],
          valid_from: DataConverter.to_date(attr[:valid_from])
        }
      end)

    {:ok, list}
  end
end
