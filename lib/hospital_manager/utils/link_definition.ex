defmodule HospitalManagerWeb.Utils.LinkDefinition do
  @moduledoc """
  Centralizes the definition of navigation links.

  Header links:
    - `main_links/0` returns maps for the top navigation.
    - `shortcut_links/0` returns maps for the secondary shortcuts.

  Footer links:
    - `footer_links/0` returns a list of groups for Hospital, Services, and Legal.
      (The Contact column is rendered directly in the footer template.)
  """

  use Gettext, backend: HospitalManagerWeb.Gettext

  # Header links (all labels are translated at compile time)
  def main_links do
    [
      %{
        label: gettext("File"),
        icon: "document-text",
        path: "#",
        visible_if: fn user -> not is_nil(user) end
      },
      %{
        label: gettext("Reports"),
        icon: "chart-bar",
        path: "#",
        visible_if: fn user -> not is_nil(user) end
      },
      %{
        label: gettext("Backoffice"),
        icon: "cog",
        path: "/backoffice",
        visible_if: fn user -> not is_nil(user) end
      },
      %{
        label: gettext("Finances"),
        icon: "currency-dollar",
        path: "#",
        visible_if: fn user -> not is_nil(user) end
      },
      %{
        label: gettext("Help"),
        icon: "question-mark-circle",
        path: "#",
        visible_if: fn user -> not is_nil(user) end
      },
      %{
        label: gettext("Backoffice"),
        icon: "shield-check",
        path: "/backoffice",
        visible_if: fn user -> user && user.role == "admin" end
      },
      %{
        label: gettext("Doctor"),
        icon: "user-circle",
        path: "/doctor",
        visible_if: fn user -> user && user.role == "doctor" end
      }
    ]
  end

  def shortcut_links do
    [
      %{
        label: gettext("Users"),
        icon: "user",
        path: "#",
        visible_if: fn user -> not is_nil(user) end
      },
      %{
        label: gettext("User Doc"),
        icon: "document-text",
        path: "#",
        visible_if: fn user -> not is_nil(user) end
      },
      %{
        label: gettext("Staff"),
        icon: "user-group",
        path: "#",
        visible_if: fn user -> not is_nil(user) end
      },
      %{
        label: gettext("Holiday"),
        icon: "calendar",
        path: "#",
        visible_if: fn user -> not is_nil(user) end
      },
      %{
        label: gettext("Edit"),
        icon: "pencil",
        path: "#",
        visible_if: fn user -> not is_nil(user) end
      },
      %{
        label: gettext("Notes"),
        icon: "clipboard",
        path: "#",
        visible_if: fn user -> not is_nil(user) end
      },
      %{
        label: gettext("Medical"),
        icon: "plus",
        path: "#",
        visible_if: fn user -> not is_nil(user) end
      },
      %{
        label: gettext("Export"),
        icon: "arrow-right-on-rectangle",
        path: "#",
        visible_if: fn user -> not is_nil(user) end
      },
      %{
        label: gettext("Import"),
        icon: "arrow-up-tray",
        path: "/backoffice/nomenclature/drugs",
        visible_if: fn user -> not is_nil(user) end
      },
      %{
        label: gettext("Document"),
        icon: "document",
        path: "#",
        visible_if: fn user -> not is_nil(user) end
      }
    ]
  end

  def footer_links do
    [
      %{
        category: gettext("Hospital"),
        links: [
          %{label: gettext("About Us"), path: "#"},
          %{label: gettext("Departments"), path: "#"},
          %{label: gettext("Doctors"), path: "#"}
        ]
      },
      %{
        category: gettext("Services"),
        links: [
          %{label: gettext("Emergency"), path: "#"},
          %{label: gettext("Surgery"), path: "#"},
          %{label: gettext("Radiology"), path: "#"}
        ]
      },
      %{
        category: gettext("Legal"),
        links: [
          %{label: gettext("Privacy Policy"), path: "#"},
          %{label: gettext("Terms of Use"), path: "#"}
        ]
      }
    ]
  end
end
