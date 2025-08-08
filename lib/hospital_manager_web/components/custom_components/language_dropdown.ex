defmodule HospitalManagerWeb.CustomComponents.LanguageDropdown do
  @moduledoc """
  A component that renders the language dropdown.
  """
  use Phoenix.Component
  use Gettext, backend: HospitalManagerWeb.Gettext

  import HospitalManagerWeb.CoreComponents
  alias Phoenix.LiveView.JS

  attr :locale, :string, default: "en"

  def language_dropdown(assigns) do
    ~H"""
    <div class="relative">
      <button
        phx-click={JS.toggle(to: "#language-dropdown")}
        class="flex items-center space-x-1 text-sm font-medium text-gray-700 hover:text-gray-900 focus:outline-none transition-colors duration-150"
      >
        <span>{@locale}</span> <.icon name="hero-chevron-down" class="h-4 w-4" />
      </button>

      <div
        id="language-dropdown"
        class="hidden origin-top-right absolute right-0 mt-2 w-32 rounded-md shadow-lg bg-white ring-1 ring-black ring-opacity-5 z-50"
        phx-click-away={JS.hide(to: "#language-dropdown")}
      >
        <.link patch="/locale/en" class="block px-4 py-2 text-sm text-gray-700 hover:bg-gray-100">
          {gettext("English")}
        </.link>

        <.link patch="/locale/ro" class="block px-4 py-2 text-sm text-gray-700 hover:bg-gray-100">
          {gettext("Romanian")}
        </.link>
      </div>
    </div>
    """
  end
end
