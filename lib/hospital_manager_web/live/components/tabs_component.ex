defmodule HospitalManagerWeb.Live.Components.TabsComponent do
  @moduledoc """
  A reusable function component for rendering a modern tabbed navigation interface.
  """
  use Phoenix.Component

  alias Phoenix.LiveView.JS

  attr :active_tab, :atom, required: true
  attr :on_change, :string, required: true

  slot :tab, required: true do
    attr :id, :atom, required: true
  end

  slot :content, required: false

  def tabs(assigns) do
    ~H"""
    <div class="relative">
      <!-- Enhanced gradient background -->
      <div class="bg-gradient-to-r from-blue-600 via-blue-500 to-indigo-600 p-1.5 rounded-t-xl shadow-lg relative overflow-hidden">
        <nav class="relative flex space-x-1" aria-label="Tabs">
          <%= for tab_slot <- @tab do %>
            <.tab id={tab_slot.id} active_tab={@active_tab} on_change={@on_change}>
              {render_slot(tab_slot)}
            </.tab>
          <% end %>
        </nav>
      </div>
      
    <!-- Enhanced bottom border with gradient -->
      <div class="h-px bg-gradient-to-r from-transparent via-gray-200 to-transparent"></div>
      
    <!-- Enhanced content wrapper (if content slot is provided) -->
      <%= if @content != [] do %>
        <div class="p-8 bg-white rounded-b-xl border-x border-b border-gray-200 shadow-xl relative overflow-hidden">
          <!-- Subtle background pattern -->
          <div class="absolute inset-0 bg-gradient-to-br from-blue-50/50 to-indigo-50/30"></div>
          
    <!-- Content -->
          <div class="relative z-10">
            {render_slot(@content)}
          </div>
          
    <!-- Bottom accent line -->
          <div class="absolute bottom-0 left-0 right-0 h-1 bg-gradient-to-r from-blue-500 to-indigo-500 opacity-10">
          </div>
        </div>
      <% end %>
    </div>
    """
  end

  defp tab(assigns) do
    ~H"""
    <div
      phx-click={JS.push(@on_change, value: %{tab: @id})}
      class={[
        "group cursor-pointer whitespace-nowrap py-3.5 px-6 font-semibold text-sm transition-all duration-300 ease-out flex items-center gap-2.5 relative",
        if @id == @active_tab do
          "bg-white text-slate-700 rounded-lg shadow-lg ring-1 ring-white/20 transform scale-[1.02]"
        else
          "text-white/90 hover:text-white hover:bg-white/15 rounded-lg hover:shadow-md hover:transform hover:scale-[1.01]"
        end
      ]}
      aria-current={if @id == @active_tab, do: "page"}
    >
      <!-- Active tab indicator -->
      <div class={[
        "absolute inset-0 rounded-lg transition-all duration-300",
        if @id == @active_tab do
          "bg-gradient-to-br from-white to-gray-50 shadow-inner"
        else
          "bg-transparent"
        end
      ]}>
      </div>
      
    <!-- Tab content -->
      <span class={[
        "relative z-10 transition-colors duration-300",
        if @id == @active_tab do
          "text-slate-700"
        else
          "text-white/90 group-hover:text-white"
        end
      ]}>
        {render_slot(@inner_block)}
      </span>
      
    <!-- Subtle glow effect for active tab -->
      <div class={[
        "absolute inset-0 rounded-lg transition-opacity duration-300",
        if @id == @active_tab do
          "opacity-20 bg-gradient-to-r from-blue-400/20 to-indigo-400/20"
        else
          "opacity-0"
        end
      ]}>
      </div>
    </div>
    """
  end
end
