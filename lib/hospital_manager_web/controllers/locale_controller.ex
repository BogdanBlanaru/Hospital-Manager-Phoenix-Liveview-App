defmodule HospitalManagerWeb.LocaleController do
  use HospitalManagerWeb, :controller
  alias HospitalManager.Accounts

  def switch(conn, %{"locale" => locale}) do
    conn =
      if current_user = conn.assigns[:current_user] do
        case Accounts.update_user_locale(current_user, locale) do
          {:ok, _user} -> conn
          {:error, _} -> conn
        end
      else
        conn
      end

    conn = put_session(conn, :locale, locale)

    referer_path =
      conn
      |> get_req_header("referer")
      |> List.first()
      |> parse_referer_url()

    redirect(conn, to: referer_path)
  end

  defp parse_referer_url(nil), do: "/"

  defp parse_referer_url(url) do
    case URI.parse(url) do
      %URI{path: path} when is_binary(path) -> path
      _ -> "/"
    end
  end
end
