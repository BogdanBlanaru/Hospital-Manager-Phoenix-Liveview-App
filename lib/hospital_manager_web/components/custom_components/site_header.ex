defmodule HospitalManagerWeb.CustomComponents.SiteHeader do
  @moduledoc """
  A component that renders the site header including top navigation and
  secondary shortcuts. Uses the centralized LinkDefinition module for
  determining which links to display.
  """

  use Phoenix.Component
  use Gettext, backend: HospitalManagerWeb.Gettext

  import HospitalManagerWeb.CoreComponents
  import HospitalManagerWeb.CustomComponents.LanguageDropdown

  alias HospitalManager.Accounts.User
  alias HospitalManagerWeb.Utils.LinkDefinition
  alias Phoenix.LiveView.JS

  attr :current_user, User, default: nil
  attr :locale, :string, default: "en"

  slot :extra_links, doc: "Additional navigation links"
  slot :user_menu_items, doc: "Additional items in user dropdown"

  def site_header(assigns) do
    assigns =
      assigns
      |> assign_new(:user_menu_items, fn -> [] end)
      |> assign_new(:extra_links, fn -> [] end)
      |> assign(:main_links, LinkDefinition.main_links())
      |> assign(:shortcut_links, LinkDefinition.shortcut_links())

    ~H"""
    <header class="bg-gray-100 border-b border-gray-200 shadow-sm" role="banner">
      <.header_top
        current_user={@current_user}
        locale={@locale}
        user_menu_items={@user_menu_items}
        main_links={@main_links}
      >
        <%= for link <- @extra_links do %>
          {render_slot(link)}
        <% end %>
      </.header_top>
      <.header_shortcuts current_user={@current_user} shortcut_links={@shortcut_links} />
    </header>
    """
  end

  defp header_top(assigns) do
    ~H"""
    <div class="max-w-screen-xl mx-auto px-4 sm:px-6 lg:px-8 flex flex-wrap items-center h-14">
      <!-- LEFT: Logo / App Name -->
      <div class="flex items-center">
        <.link navigate="/" class="flex items-center hover:opacity-80 transition-opacity duration-150">
          <.icon name="hero-document-text" class="h-6 w-6 text-blue-600" />
          <span class="ml-2 text-xl font-bold text-gray-800">
            {gettext("HospitalManager")}
          </span>
        </.link>
      </div>
      
    <!-- MAIN TOOLBAR LINKS (visible on desktop only) -->
      <%= if @current_user do %>
        <nav class="ml-8 hidden md:flex items-center space-x-6" aria-label="Main navigation">
          <%= for link <- @main_links do %>
            <%= if link.visible_if.(@current_user) do %>
              <.link
                navigate={link.path}
                class="inline-flex items-center text-sm text-gray-700 hover:text-blue-600 transition-colors duration-150"
                aria-label={link.label}
              >
                <!-- Prepend "hero-" to the icon so that it forms the exact class name -->
                <.icon name={"hero-#{link.icon}"} class="h-5 w-5 mr-1" />
                {link.label}
              </.link>
            <% end %>
          <% end %>
          {render_slot(@inner_block)}
        </nav>
      <% end %>
      
    <!-- RIGHT SIDE: Mobile Toolbar Dropdown, Language & User Dropdowns -->
      <div class="ml-auto flex items-center space-x-4">
        <!-- MOBILE TOOLBAR DROPDOWN -->
        <div class="relative md:hidden">
          <button
            phx-click={JS.toggle(to: "#mobile-menu")}
            class="flex items-center text-sm font-medium text-gray-700 hover:text-gray-900 focus:outline-none transition-colors duration-150"
          >
            <.icon name="hero-bars-3" class="h-5 w-5 mr-1" />
            <span>{gettext("Menu")}</span>
            <.icon name="hero-chevron-down" class="h-4 w-4" />
          </button>

          <div
            id="mobile-menu"
            class="hidden origin-top-left absolute left-0 mt-2 w-48 rounded-md shadow-lg bg-white ring-1 ring-black ring-opacity-5 z-50"
            phx-click-away={JS.hide(to: "#mobile-menu")}
          >
            <div class="py-1">
              <%= for link <- @main_links do %>
                <%= if link.visible_if.(@current_user) do %>
                  <.link
                    navigate={link.path}
                    class="block px-4 py-2 text-sm text-gray-700 hover:bg-gray-100"
                  >
                    {link.label}
                  </.link>
                <% end %>
              <% end %>
            </div>
          </div>
        </div>
        
    <!-- LANGUAGE DROPDOWN -->
        <.language_dropdown locale={@locale} />
        
    <!-- USER DROPDOWN -->
        <%= if @current_user do %>
          <div class="relative">
            <button
              phx-click={JS.toggle(to: "#user-dropdown")}
              class="flex items-center space-x-1 text-sm font-medium text-gray-700 hover:text-gray-900 focus:outline-none transition-colors duration-150"
            >
              <span class="truncate max-w-[100px]">{@current_user.email}</span>
              <.icon name="hero-user-circle" class="h-4 w-4" />
            </button>
            <div
              id="user-dropdown"
              class="hidden origin-top-right absolute right-0 mt-2 w-48 rounded-md shadow-lg bg-white ring-1 ring-black ring-opacity-5 z-50"
              phx-click-away={JS.hide(to: "#user-dropdown")}
            >
              <div class="py-1">
                <.link
                  navigate="/auth/users/profile"
                  class="block px-4 py-2 text-sm text-gray-700 hover:bg-gray-100"
                  phx-click={JS.hide(to: "#user-dropdown")}
                >
                  {gettext("Profile")}
                </.link>
                <.link
                  navigate="/auth/users/settings"
                  class="block px-4 py-2 text-sm text-gray-700 hover:bg-gray-100"
                  phx-click={JS.hide(to: "#user-dropdown")}
                >
                  {gettext("Settings")}
                </.link>
                <%= if @current_user.role == "admin" do %>
                  <.link
                    navigate="/admin/settings"
                    class="block px-4 py-2 text-sm text-gray-700 hover:bg-gray-100"
                    phx-click={JS.hide(to: "#user-dropdown")}
                  >
                    {gettext("Admin Settings")}
                  </.link>
                  <.link
                    navigate="/admin/panel"
                    class="block px-4 py-2 text-sm text-gray-700 hover:bg-gray-100"
                    phx-click={JS.hide(to: "#user-dropdown")}
                  >
                    {gettext("Admin Panel")}
                  </.link>
                <% end %>
                <%= if @current_user.role == "doctor" do %>
                  <.link
                    navigate="/doctor/settings"
                    class="block px-4 py-2 text-sm text-gray-700 hover:bg-gray-100"
                    phx-click={JS.hide(to: "#user-dropdown")}
                  >
                    {gettext("Doctor Portal")}
                  </.link>
                <% end %>
                <%= for item <- @user_menu_items do %>
                  {render_slot(item)}
                <% end %>
                <.link
                  href="/auth/users/log_out"
                  method="delete"
                  class="block px-4 py-2 text-sm text-gray-700 hover:bg-gray-100"
                  phx-click={JS.hide(to: "#user-dropdown")}
                >
                  {gettext("Log out")}
                </.link>
              </div>
            </div>
          </div>
        <% else %>
          <div class="flex items-center space-x-4">
            <.link
              navigate="/auth/users/register"
              class="text-sm font-medium text-gray-700 hover:text-gray-900"
            >
              {gettext("Register")}
            </.link>
            <.link
              navigate="/auth/users/log_in"
              class="text-sm font-medium text-gray-700 hover:text-gray-900"
            >
              {gettext("Log in")}
            </.link>
          </div>
        <% end %>
      </div>
    </div>
    """
  end

  defp header_shortcuts(assigns) do
    ~H"""
    <%= if @current_user do %>
      <div class="bg-gray-50 border-t border-gray-200 py-2">
        <div class="max-w-screen-xl mx-auto px-4 flex flex-wrap items-center gap-4">
          <%= for link <- @shortcut_links do %>
            <%= if link.visible_if.(@current_user) do %>
              <.link
                navigate={link.path}
                title={link.label}
                class="inline-flex items-center px-2 py-1 space-x-1 rounded-md text-gray-600 hover:text-blue-600 hover:bg-gray-200 transition-colors duration-150 focus:outline-none"
                aria-label={link.label}
              >
                <.icon name={"hero-#{link.icon}"} class="h-5 w-5" />
                <span>{link.label}</span>
              </.link>
            <% end %>
          <% end %>
        </div>
      </div>
    <% end %>
    """
  end
end
