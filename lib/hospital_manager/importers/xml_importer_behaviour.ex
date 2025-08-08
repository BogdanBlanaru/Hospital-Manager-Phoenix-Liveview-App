defmodule HospitalManager.Importers.XmlImporterBehaviour do
  @moduledoc """
  Behaviour for XML importers. Each nomenclature XML importer must implement the parse/1 function.
  """

  @callback parse(xml_content :: String.t()) ::
              {:ok, list(map())} | {:error, any()}
end
