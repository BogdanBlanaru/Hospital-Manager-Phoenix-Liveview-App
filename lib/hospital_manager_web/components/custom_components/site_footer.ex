defmodule HospitalManagerWeb.CustomComponents.SiteFooter do
  @moduledoc """
  A component that renders the site footer with links and contact information.
  """

  use Phoenix.Component
  use Gettext, backend: HospitalManagerWeb.Gettext

  import HospitalManagerWeb.CoreComponents

  alias HospitalManagerWeb.Utils.LinkDefinition

  def site_footer(assigns) do
    assigns = assign(assigns, :footer_links, LinkDefinition.footer_links())

    ~H"""
    <footer class="bg-gray-50" role="contentinfo">
      <div class="max-w-7xl mx-auto py-12 px-4 sm:px-6 lg:px-8">
        <.footer_links footer_links={@footer_links} />
        <.footer_bottom />
      </div>
    </footer>
    """
  end

  defp footer_links(assigns) do
    ~H"""
    <div class="grid grid-cols-2 md:grid-cols-4 gap-8">
      <%= for category <- @footer_links do %>
        <div class="space-y-4">
          <h3 class="text-sm font-semibold text-gray-900 tracking-wider uppercase">
            {category.category}
          </h3>
          <div class="space-y-2">
            <%= for link <- category.links do %>
              <.link
                navigate={link.path}
                class="text-sm text-gray-500 hover:text-gray-900 block"
                aria-label={link.label}
              >
                {link.label}
              </.link>
            <% end %>
          </div>
        </div>
      <% end %>

      <div class="space-y-4">
        <h3 class="text-sm font-semibold text-gray-900 tracking-wider uppercase">
          {gettext("Contact")}
        </h3>
        <div class="space-y-2">
          <p class="text-sm text-gray-500">
            Codlea Hospital<br /> Brasov
          </p>
          <p class="text-sm text-gray-500">
            {gettext("Phone")}: +40 755 123 456
          </p>
          <p class="text-sm text-gray-500">
            {gettext("Email")}: info@hospitalmanager.com
          </p>
        </div>
      </div>
    </div>
    """
  end

  defp footer_bottom(assigns) do
    ~H"""
    <div class="mt-8 pt-8 border-t border-gray-200 flex flex-col md:flex-row justify-between items-center">
      <p class="text-sm text-gray-500">
        &copy; {DateTime.utc_now().year} {gettext("HospitalManager")}. {gettext(
          "All rights reserved."
        )}
      </p>
      <div class="mt-4 md:mt-0 flex space-x-6">
        <.link navigate="#" class="text-gray-400 hover:text-gray-500">
          <span class="sr-only">Facebook</span>
          <.icon name="hero-users-solid" class="h-6 w-6" />
        </.link>
      </div>
    </div>
    """
  end
end
