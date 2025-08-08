defmodule HospitalManager.Utils.UserUtils do
  alias HospitalManager.Constants
  use Gettext, backend: HospitalManagerWeb.Gettext

  # import SweetXml

  @moduledoc """
    This module is for User Utility Functions.
  """

  def extract_gender_from_pid(<<first::utf8, _rest::binary>>) when first in [?1, ?3, ?5],
    do: Constants.get_male_gender()

  def extract_gender_from_pid(<<first::utf8, _rest::binary>>) when first in [?2, ?4, ?6],
    do: Constants.get_female_gender()

  def extract_gender_from_pid(_), do: nil

  @doc """
    This function returns the gender to be displayed in the UI
  """
  def get_gender(value) do
    case value do
      "M" -> gettext("Male")
      "F" -> gettext("Female")
      _ -> nil
    end
  end

  def calculate_cid(pid) when is_binary(pid) do
    calculate_cid(pid, Date.utc_today())
  end

  def calculate_cid(pid, %Date{} = date) do
    calculate_cid(pid, Date.to_iso8601(date))
  end

  # def calculate_cid(pid, date_iso) when is_binary(pid) and is_binary(date_iso) do
  #   if Mix.env() == :dev or Mix.env() == :test do
  #     String.duplicate("0", 13)
  #   else
  #     try do
  #       with {:ok, wsdl} <- Soap.init_model("https://siui.cnas.ro/SiuiInsuredWS?wsdl", :url),
  #            {:ok, %{body: response_xml}} <-
  #              Soap.call(wsdl, "getInsured", %{pid: pid, requestDate: date_iso}),
  #            {:ok, parsed_response} <- parse_insured_response(response_xml),
  #            cid when not is_nil(cid) <- parsed_response[:cid] do
  #         cid
  #       else
  #         _ -> String.duplicate("9", 13)
  #       end
  #     rescue
  #       _ -> String.duplicate("9", 13)
  #     end
  #   end
  # end
  def calculate_cid(_pid, _date_iso), do: String.duplicate("1", 13)

  # defp parse_insured_response(xml_response) do
  #   case SweetXml.parse(xml_response) do
  #     {:ok, parsed} ->
  #       cid = parsed |> xpath(~x"//CID/text()"s)
  #       {:ok, %{cid: cid}}

  #     _ ->
  #       {:error, "Invalid XML response"}
  #   end
  # end

  def extract_birth_date_from_pid(
        <<first::utf8, y1::utf8, y2::utf8, m1::utf8, m2::utf8, d1::utf8, d2::utf8, _rest::binary>>
      ) do
    with {:ok, century} <- century_from_first_char(first),
         year = (y1 - ?0) * 10 + (y2 - ?0),
         month = (m1 - ?0) * 10 + (m2 - ?0),
         day = (d1 - ?0) * 10 + (d2 - ?0),
         {:ok, date} <- Date.new(century + year, month, day) do
      {:ok, date}
    else
      _ -> :error
    end
  end

  def extract_birth_date_from_pid(_), do: :error

  defp century_from_first_char(char) when char in [?1, ?2], do: {:ok, 1900}
  defp century_from_first_char(char) when char in [?3, ?4], do: {:ok, 1800}
  defp century_from_first_char(char) when char in [?5, ?6, ?7, ?8], do: {:ok, 2000}
  defp century_from_first_char(_), do: :error
end
