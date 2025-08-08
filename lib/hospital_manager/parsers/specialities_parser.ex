defmodule HospitalManager.Parsers.SpecialitiesParser do
  @moduledoc """
  Parses and transforms a Specialities XML into a list of %{code, name, valid_from} maps.
  Implements the XmlImporterBehaviour.
  """

  @behaviour HospitalManager.Importers.XmlImporterBehaviour
  import SweetXml, except: [parse: 1]
  require Logger

  alias HospitalManager.Utils.DataConverter

  defp extract_specialities(doc) do
    spec = [code: ~x"./@code"S, name: ~x"./@name"S, valid_from: ~x"./@validFrom"S]
    xpath = ~x"//Speciality"l
    result = SweetXml.xpath(doc, xpath, spec)
    result
  end

  @impl true
  @spec parse(String.t()) ::
          {:ok, [%{code: String.t(), name: String.t(), valid_from: Date.t() | nil}]}
          | {:error, any()}
  def parse(xml) when is_binary(xml) do
    with {:ok, doc} <- do_parse(xml),
         attrs <- extract_specialities(doc),
         {:ok, list} <- transform(attrs) do
      Logger.info("Parsed #{length(list)} specialities.")
      {:ok, list}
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

  defp transform([_ | _] = list) do
    result =
      Enum.map(list, fn %{code: c, name: n, valid_from: vf} ->
        %{code: c, name: n, valid_from: DataConverter.to_date(vf)}
      end)

    {:ok, result}
  end
end
