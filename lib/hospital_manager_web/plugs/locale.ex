defmodule HospitalManagerWeb.Plugs.Locale do
  @moduledoc """
  Plug that sets the locale. It first tries to retrieve it
  in order from:
  - the current user's preferences (if the user is authenticated)
  - the query parameters (e.g. `?locale=en`)
  - the current session
  - cookies
  - platform settings (configured in Backoffice)
  If the locale can't be determined by the above means
  the plug returns the `Plug.Conn` struct unchanged.
  If the locale is determined, the plug sets it for `Gettext`.
  Then, it persists the locale in the session and cookies
  under the `"locale"` key.
  """
  import Plug.Conn

  use Gettext, backend: HospitalManagerWeb.Gettext

  alias HospitalManager.Accounts.User

  @locales Gettext.known_locales(HospitalManagerWeb.Gettext)

  def init(_opts), do: nil

  def call(conn, _opts) do
    case from_current_user(conn) || from_params(conn) || from_session(conn) || from_cookies(conn) ||
           from_platform_settings() do
      nil ->
        conn

      locale ->
        Gettext.put_locale(locale)

        conn
        |> assign(:locale, locale)
        |> persist_locale_in_session(locale)
        |> persist_locale_in_cookies(locale)
    end
  end

  defp from_current_user(%Plug.Conn{assigns: %{current_user: %User{locale: locale}}}) do
    validate_locale(locale)
  end

  defp from_current_user(_conn), do: nil

  defp from_params(conn) do
    conn.params["locale"]
    |> validate_locale()
  end

  defp from_session(conn) do
    conn
    |> get_session(:locale)
    |> validate_locale()
  end

  defp from_cookies(conn) do
    conn.cookies["locale"]
    |> validate_locale()
  end

  defp from_platform_settings, do: "en"

  defp validate_locale(locale) when locale in @locales, do: locale

  defp validate_locale(_locale), do: nil

  defp persist_locale_in_session(conn, locale) do
    existing_locale = get_session(conn, "locale")

    if !existing_locale || existing_locale != locale do
      put_session(conn, "locale", locale)
    else
      conn
    end
  end

  defp persist_locale_in_cookies(%Plug.Conn{cookies: %{"locale" => locale}} = conn, locale),
    do: conn

  defp persist_locale_in_cookies(conn, locale) do
    put_resp_cookie(conn, "locale", locale, max_age: 10 * 24 * 60 * 60)
  end
end
