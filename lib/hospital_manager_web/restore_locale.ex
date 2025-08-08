defmodule HospitalManagerWeb.RestoreLocale do
  use Phoenix.LiveView

  use Gettext, backend: HospitalManagerWeb.Gettext

  alias HospitalManager.Accounts.User
  alias Phoenix.LiveView.Socket

  @locales Gettext.known_locales(HospitalManagerWeb.Gettext)

  @moduledoc """
  Finds the user's locale and sets it in the socket assigns.
  """
  def on_mount(:default, params, session, socket) do
    locale =
      from_current_user(socket) || from_params(params) || from_session(session) ||
        from_cookies(socket) || from_platform_settings()

    Gettext.put_locale(HospitalManagerWeb.Gettext, locale)
    {:cont, assign(socket, :locale, locale)}
  end

  defp from_current_user(%Socket{assigns: %{current_user: %User{locale: locale}}}) do
    validate_locale(locale)
  end

  defp from_current_user(_socket), do: nil

  defp from_params(%{"locale" => locale}), do: validate_locale(locale)

  defp from_params(_params), do: nil

  defp from_session(%{"locale" => locale}), do: validate_locale(locale)

  defp from_session(_session), do: nil

  defp from_cookies(%Socket{assigns: %{conn: %Plug.Conn{req_cookies: %{"locale" => locale}}}}),
    do: validate_locale(locale)

  defp from_cookies(_socket), do: nil

  defp from_platform_settings, do: "en"

  defp validate_locale(locale) when locale in @locales, do: locale

  defp validate_locale(_locale), do: nil
end
