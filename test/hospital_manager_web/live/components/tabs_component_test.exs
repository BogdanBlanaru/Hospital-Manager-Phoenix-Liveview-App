defmodule HospitalManagerWeb.Live.Components.TabsComponentTest do
  use ExUnit.Case, async: true
  import Phoenix.Component
  import Phoenix.LiveViewTest

  alias HospitalManagerWeb.Live.Components.TabsComponent

  describe "tabs/1" do
    test "renders basic tab structure with required attributes" do
      assigns = %{
        active_tab: :patients,
        on_change: "change_tab"
      }

      html =
        rendered_to_string(~H"""
        <TabsComponent.tabs active_tab={@active_tab} on_change={@on_change}>
          <:tab id={:patients}>Patients</:tab>
          <:tab id={:doctors}>Doctors</:tab>
        </TabsComponent.tabs>
        """)

      assert html =~ ~s(class="relative")
      assert html =~ ~s(bg-gradient-to-r from-blue-600 via-blue-500 to-indigo-600)
      assert html =~ ~s(aria-label="Tabs")
      assert html =~ "Patients"
      assert html =~ "Doctors"
    end

    test "renders active tab with correct styling" do
      assigns = %{
        active_tab: :patients,
        on_change: "change_tab"
      }

      html =
        rendered_to_string(~H"""
        <TabsComponent.tabs active_tab={@active_tab} on_change={@on_change}>
          <:tab id={:patients}>Patients</:tab>
          <:tab id={:doctors}>Doctors</:tab>
        </TabsComponent.tabs>
        """)

      # Active tab should have specific classes
      assert html =~ ~s(bg-white text-slate-700 rounded-lg shadow-lg)
      assert html =~ ~s(aria-current="page")

      # Inactive tab should have different classes
      assert html =~ ~s(text-white/90 hover:text-white hover:bg-white/15)
    end

    test "renders content slot when provided" do
      assigns = %{
        active_tab: :patients,
        on_change: "change_tab"
      }

      html =
        rendered_to_string(~H"""
        <TabsComponent.tabs active_tab={@active_tab} on_change={@on_change}>
          <:tab id={:patients}>Patients</:tab>
          <:tab id={:doctors}>Doctors</:tab>
          <:content>
            <div>This is the content area</div>
          </:content>
        </TabsComponent.tabs>
        """)

      assert html =~ ~s(p-8 bg-white rounded-b-xl border-x border-b border-gray-200)
      assert html =~ "This is the content area"
      assert html =~ ~s(bg-gradient-to-br from-blue-50/50 to-indigo-50/30)
    end

    test "does not render content area when content slot is empty" do
      assigns = %{
        active_tab: :patients,
        on_change: "change_tab"
      }

      html =
        rendered_to_string(~H"""
        <TabsComponent.tabs active_tab={@active_tab} on_change={@on_change}>
          <:tab id={:patients}>Patients</:tab>
          <:tab id={:doctors}>Doctors</:tab>
        </TabsComponent.tabs>
        """)

      refute html =~ ~s(p-8 bg-white rounded-b-xl)
    end

    test "renders multiple tabs with correct phx-click events" do
      assigns = %{
        active_tab: :patients,
        on_change: "handle_tab_change"
      }

      html =
        rendered_to_string(~H"""
        <TabsComponent.tabs active_tab={@active_tab} on_change={@on_change}>
          <:tab id={:patients}>Patients</:tab>
          <:tab id={:doctors}>Doctors</:tab>
          <:tab id={:appointments}>Appointments</:tab>
        </TabsComponent.tabs>
        """)

      # Check that phx-click events are properly set up
      assert html =~ ~s(phx-click=)
      assert html =~ "handle_tab_change"

      # All three tabs should be rendered
      assert html =~ "Patients"
      assert html =~ "Doctors"
      assert html =~ "Appointments"
    end

    test "handles different active tab selections" do
      # Test with :doctors as active tab
      assigns = %{
        active_tab: :doctors,
        on_change: "change_tab"
      }

      html =
        rendered_to_string(~H"""
        <TabsComponent.tabs active_tab={@active_tab} on_change={@on_change}>
          <:tab id={:patients}>Patients</:tab>
          <:tab id={:doctors}>Doctors</:tab>
        </TabsComponent.tabs>
        """)

      # Should still render both tabs but with different active states
      assert html =~ "Patients"
      assert html =~ "Doctors"
      assert html =~ ~s(bg-white text-slate-700 rounded-lg shadow-lg)
    end

    test "renders complex tab content with HTML" do
      assigns = %{
        active_tab: :patients,
        on_change: "change_tab"
      }

      html =
        rendered_to_string(~H"""
        <TabsComponent.tabs active_tab={@active_tab} on_change={@on_change}>
          <:tab id={:patients}>
            <span class="icon">👥</span>
            <span>Patients</span>
          </:tab>
          <:tab id={:doctors}>
            <span class="icon">👨‍⚕️</span>
            <span>Doctors</span>
          </:tab>
        </TabsComponent.tabs>
        """)

      assert html =~ ~s(class="icon")
      assert html =~ "👥"
      assert html =~ "👨‍⚕️"
      assert html =~ "Patients"
      assert html =~ "Doctors"
    end

    test "renders with single tab" do
      assigns = %{
        active_tab: :only_tab,
        on_change: "change_tab"
      }

      html =
        rendered_to_string(~H"""
        <TabsComponent.tabs active_tab={@active_tab} on_change={@on_change}>
          <:tab id={:only_tab}>Only Tab</:tab>
        </TabsComponent.tabs>
        """)

      assert html =~ "Only Tab"
      assert html =~ ~s(bg-white text-slate-700 rounded-lg shadow-lg)
      assert html =~ ~s(aria-current="page")
    end

    test "renders gradient and styling elements" do
      assigns = %{
        active_tab: :patients,
        on_change: "change_tab"
      }

      html =
        rendered_to_string(~H"""
        <TabsComponent.tabs active_tab={@active_tab} on_change={@on_change}>
          <:tab id={:patients}>Patients</:tab>
        </TabsComponent.tabs>
        """)

      # Check for gradient backgrounds
      assert html =~ ~s(bg-gradient-to-r from-blue-600 via-blue-500 to-indigo-600)
      assert html =~ ~s(bg-gradient-to-r from-transparent via-gray-200 to-transparent)

      # Check for styling classes
      assert html =~ ~s(shadow-lg)
      assert html =~ ~s(rounded-t-xl)
    end

    test "handles atom IDs correctly" do
      assigns = %{
        active_tab: :tab_with_underscore,
        on_change: "change_tab"
      }

      html =
        rendered_to_string(~H"""
        <TabsComponent.tabs active_tab={@active_tab} on_change={@on_change}>
          <:tab id={:tab_with_underscore}>Tab With Underscore</:tab>
          <:tab id={:another_tab}>Another Tab</:tab>
        </TabsComponent.tabs>
        """)

      assert html =~ "Tab With Underscore"
      assert html =~ "Another Tab"
      assert html =~ ~s(bg-white text-slate-700 rounded-lg shadow-lg)
    end
  end

  describe "edge cases and error handling" do
    test "handles empty tab content gracefully" do
      assigns = %{
        active_tab: :empty,
        on_change: "change_tab"
      }

      html =
        rendered_to_string(~H"""
        <TabsComponent.tabs active_tab={@active_tab} on_change={@on_change}>
          <:tab id={:empty}></:tab>
        </TabsComponent.tabs>
        """)

      # Should still render the tab structure even with empty content
      assert html =~ ~s(class="relative")
      assert html =~ ~s(bg-gradient-to-r from-blue-600 via-blue-500 to-indigo-600)
    end

    test "handles active tab that doesn't exist in tab list" do
      assigns = %{
        active_tab: :nonexistent,
        on_change: "change_tab"
      }

      html =
        rendered_to_string(~H"""
        <TabsComponent.tabs active_tab={@active_tab} on_change={@on_change}>
          <:tab id={:patients}>Patients</:tab>
          <:tab id={:doctors}>Doctors</:tab>
        </TabsComponent.tabs>
        """)

      # Should render tabs but none should be active
      assert html =~ "Patients"
      assert html =~ "Doctors"
      refute html =~ ~s(aria-current="page")
      # All tabs should have inactive styling
      assert html =~ ~s(text-white/90 hover:text-white hover:bg-white/15)
    end
  end

  describe "accessibility" do
    test "includes proper ARIA attributes" do
      assigns = %{
        active_tab: :patients,
        on_change: "change_tab"
      }

      html =
        rendered_to_string(~H"""
        <TabsComponent.tabs active_tab={@active_tab} on_change={@on_change}>
          <:tab id={:patients}>Patients</:tab>
          <:tab id={:doctors}>Doctors</:tab>
        </TabsComponent.tabs>
        """)

      assert html =~ ~s(aria-label="Tabs")
      assert html =~ ~s(aria-current="page")
    end

    test "does not include aria-current for inactive tabs" do
      assigns = %{
        active_tab: :patients,
        on_change: "change_tab"
      }

      html =
        rendered_to_string(~H"""
        <TabsComponent.tabs active_tab={@active_tab} on_change={@on_change}>
          <:tab id={:patients}>Patients</:tab>
          <:tab id={:doctors}>Doctors</:tab>
        </TabsComponent.tabs>
        """)

      # Should only have one aria-current="page" for the active tab
      assert Regex.scan(~r/aria-current="page"/, html) |> length() == 1
    end
  end

  describe "CSS classes and styling" do
    test "applies correct transition and animation classes" do
      assigns = %{
        active_tab: :patients,
        on_change: "change_tab"
      }

      html =
        rendered_to_string(~H"""
        <TabsComponent.tabs active_tab={@active_tab} on_change={@on_change}>
          <:tab id={:patients}>Patients</:tab>
        </TabsComponent.tabs>
        """)

      assert html =~ ~s(transition-all duration-300 ease-out)
      assert html =~ ~s(transition-colors duration-300)
      assert html =~ ~s(transition-opacity duration-300)
    end

    test "applies correct hover and focus states" do
      assigns = %{
        active_tab: :doctors,
        on_change: "change_tab"
      }

      html =
        rendered_to_string(~H"""
        <TabsComponent.tabs active_tab={@active_tab} on_change={@on_change}>
          <:tab id={:patients}>Patients</:tab>
          <:tab id={:doctors}>Doctors</:tab>
        </TabsComponent.tabs>
        """)

      # Inactive tab should have hover states
      assert html =~ ~s(hover:text-white hover:bg-white/15)
      assert html =~ ~s(hover:shadow-md hover:transform hover:scale-[1.01])

      # Active tab should have different styling
      assert html =~ ~s(transform scale-[1.02])
    end
  end
end
