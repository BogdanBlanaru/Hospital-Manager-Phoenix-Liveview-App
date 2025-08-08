defmodule HospitalManagerWeb.Components.Breadcrumb do
  @moduledoc """
  A reusable breadcrumb navigation component for Phoenix LiveView applications.
  Provides a modern, animated breadcrumb trail with medical-themed styling.
  """
  use Phoenix.Component
  import HospitalManagerWeb.CoreComponents

  @doc """
  Renders a breadcrumb navigation trail.

  ## Examples

      <.breadcrumb items={[
        %{label: "Home", path: "/", icon: "home"},
        %{label: "Patients", path: "/backoffice/patients", icon: "users"},
        %{label: "John Doe", path: nil, active: true}
      ]} />

  ## Attributes

    * `:items` - List of breadcrumb items with :label, :path, optional :icon, and :active fields
    * `:separator` - Custom separator between items (default: chevron)
    * `:class` - Additional CSS classes
  """
  attr :items, :list, required: true
  attr :separator, :string, default: "chevron"
  attr :class, :string, default: ""
  attr :rest, :global

  def breadcrumb(assigns) do
    ~H"""
    <nav
      aria-label="Breadcrumb"
      class={[
        "breadcrumb-container",
        "bg-white/80 backdrop-blur-lg shadow-sm rounded-xl px-4 py-3 mb-6",
        "border border-gray-100/50",
        "animate-fade-in-down",
        @class
      ]}
      {@rest}
    >
      <ol class="flex items-center space-x-2 overflow-x-auto custom-scrollbar">
        <%= for {item, index} <- Enum.with_index(@items) do %>
          <li class="flex items-center breadcrumb-item" data-index={index}>
            <%= if index > 0 do %>
              <.separator type={@separator} />
            <% end %>

            <%= if item[:active] do %>
              <span class={[
                "breadcrumb-active",
                "flex items-center px-3 py-1.5 text-sm font-medium",
                "text-blue-600 bg-blue-50 rounded-lg",
                "animate-pulse-subtle"
              ]}>
                <%= if item[:icon] do %>
                  <.icon name={item[:icon]} class="w-4 h-4 mr-2" />
                <% end %>
                {item.label}
              </span>
            <% else %>
              <.link
                navigate={item.path}
                class={[
                  "breadcrumb-link",
                  "flex items-center px-3 py-1.5 text-sm",
                  "text-gray-500 hover:text-blue-600",
                  "hover:bg-blue-50/50 rounded-lg",
                  "transition-all duration-200",
                  "hover:shadow-sm",
                  "relative group"
                ]}
              >
                <span class="absolute inset-0 bg-gradient-to-r from-blue-500/0 via-blue-500/5 to-blue-500/0 opacity-0 group-hover:opacity-100 rounded-lg transition-opacity duration-300">
                </span>
                <%= if item[:icon] do %>
                  <.icon name={item[:icon]} class="w-4 h-4 mr-2 relative z-10" />
                <% end %>
                <span class="relative z-10">{item.label}</span>
              </.link>
            <% end %>
          </li>
        <% end %>
      </ol>
    </nav>
    """
  end

  attr :type, :string, default: "chevron"
  attr :class, :string, default: ""

  defp separator(assigns) do
    ~H"""
    <span class={["mx-2 text-gray-300", @class]}>
      <%= case @type do %>
        <% "chevron" -> %>
          <svg class="w-4 h-4" fill="none" stroke="currentColor" viewBox="0 0 24 24">
            <path stroke-linecap="round" stroke-linejoin="round" stroke-width="2" d="M9 5l7 7-7 7" />
          </svg>
        <% "slash" -> %>
          <span class="text-gray-400">/</span>
        <% "arrow" -> %>
          <svg class="w-4 h-4" fill="none" stroke="currentColor" viewBox="0 0 24 24">
            <path
              stroke-linecap="round"
              stroke-linejoin="round"
              stroke-width="2"
              d="M13 5l7 7-7 7M5 5l7 7-7 7"
            />
          </svg>
        <% "dot" -> %>
          <span class="text-gray-400">•</span>
        <% _ -> %>
          <svg class="w-4 h-4" fill="none" stroke="currentColor" viewBox="0 0 24 24">
            <path stroke-linecap="round" stroke-linejoin="round" stroke-width="2" d="M9 5l7 7-7 7" />
          </svg>
      <% end %>
    </span>
    """
  end
end
