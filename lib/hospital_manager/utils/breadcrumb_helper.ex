defmodule HospitalManager.Utils.BreadcrumbHelper do
  @moduledoc """
  Helper functions for managing breadcrumb navigation across the application.
  Provides utilities to build breadcrumb trails based on current routes.
  """

  use Gettext, backend: HospitalManagerWeb.Gettext

  @doc """
  Builds breadcrumb items based on the current LiveView action and params.
  """
  def build_breadcrumbs(_socket, view_module, action, params \\ %{}) do
    auth_modules = [
      HospitalManagerWeb.Auth.UserSettingsLive,
      HospitalManagerWeb.Auth.UserProfileLive
    ]

    items = module_breadcrumbs(view_module, action, params)

    if view_module in auth_modules do
      items
    else
      base_breadcrumbs() ++ items
    end
  end

  @doc """
  Assigns breadcrumbs to the socket.
  """
  def assign_breadcrumbs(socket, view_module, action, params \\ %{}) do
    breadcrumbs = build_breadcrumbs(socket, view_module, action, params)
    Phoenix.Component.assign(socket, :breadcrumbs, breadcrumbs)
  end

  # Base breadcrumbs that appear on all pages
  defp base_breadcrumbs do
    [
      %{
        label: gettext("Backoffice"),
        path: "/backoffice",
        icon: "hero-shield-check"
      }
    ]
  end

  # Module-specific breadcrumbs
  defp module_breadcrumbs(HospitalManagerWeb.Live.Patient.Index, :index, _params) do
    [
      %{
        label: gettext("Patients"),
        path: nil,
        icon: "hero-users",
        active: true
      }
    ]
  end

  defp module_breadcrumbs(HospitalManagerWeb.DrugsLive.DrugsNomenclature.Index, :index, _params) do
    [
      %{
        label: gettext("Drugs"),
        path: "/backoffice/nomenclature/drugs",
        icon: "hero-beaker",
        active: true
      }
    ]
  end

  defp module_breadcrumbs(
         HospitalManagerWeb.SpecialitiesLive.SpecialitiesNomenclature.Index,
         :index,
         _params
       ) do
    [
      %{
        label: gettext("Specialities"),
        path: "/backoffice/nomenclature/specialities",
        icon: "hero-academic-cap",
        active: true
      }
    ]
  end

  defp module_breadcrumbs(
         HospitalManagerWeb.MedicalDoctorsLive.MedicalDoctorsNomenclature.Index,
         :index,
         _params
       ) do
    [
      %{
        label: gettext("Medical Doctors"),
        path: "/backoffice/nomenclature/doctors",
        icon: "hero-user-group",
        active: true
      }
    ]
  end

  defp module_breadcrumbs(
         HospitalManagerWeb.DiagnosesLive.DiagnosesNomenclature.Index,
         :index,
         _params
       ) do
    [
      %{
        label: gettext("Diagnoses"),
        path: "/backoffice/nomenclature/diagnoses",
        icon: "hero-clipboard-document-list",
        active: true
      }
    ]
  end

  defp module_breadcrumbs(HospitalManagerWeb.Live.Contracts.ContractTypes.Index, :index, _params) do
    [
      %{
        label: gettext("Contract Types"),
        path: nil,
        icon: "hero-document-text",
        active: true
      }
    ]
  end

  defp module_breadcrumbs(HospitalManagerWeb.Live.LaboratoryService.Index, :index, _params) do
    [
      %{
        label: gettext("Laboratory Service"),
        path: nil,
        icon: "hero-clipboard-document-check",
        active: true
      }
    ]
  end

  defp module_breadcrumbs(HospitalManagerWeb.Live.Contracts.SupplierLive.Index, :index, _params) do
    [
      %{
        label: gettext("Suppliers"),
        path: nil,
        icon: "hero-truck",
        active: true
      }
    ]
  end

  defp module_breadcrumbs(HospitalManagerWeb.Live.Contracts.ContractsLive.Index, :index, _params) do
    [
      %{
        label: gettext("Contracts"),
        path: nil,
        icon: "hero-truck",
        active: true
      }
    ]
  end

  defp module_breadcrumbs(
         HospitalManagerWeb.Live.Contracts.ContractsLaboratoryServicesLive.Index,
         :index,
         _params
       ) do
    [
      %{
        label: gettext("Contracts Laboratory Services"),
        path: nil,
        icon: "hero-truck",
        active: true
      }
    ]
  end

  defp module_breadcrumbs(HospitalManagerWeb.DoctorsLive.Index, :index, _params) do
    [
      %{
        label: gettext("Doctors"),
        path: nil,
        icon: "hero-user-circle",
        active: true
      }
    ]
  end

  defp module_breadcrumbs(HospitalManagerWeb.HospitalisationLive.Index, :index, _params) do
    [
      %{
        label: gettext("Hospitalisations"),
        path: nil,
        icon: "hero-clipboard-document-list",
        active: true
      }
    ]
  end

  defp module_breadcrumbs(HospitalManagerWeb.HospitalisationLive.Show, :show, %{"id" => id}) do
    [
      %{
        label: gettext("Hospitalisations"),
        path: "/backoffice/hospitalisations",
        icon: "hero-clipboard-document-list"
      },
      %{
        label: gettext("Hospitalisation details #%{id}", id: id),
        path: nil,
        icon: "hero-chevron-right",
        active: true
      }
    ]
  end

  defp module_breadcrumbs(HospitalManagerWeb.Live.PharmacyInventoryLive.Index, :index, _params) do
    [
      %{
        label: gettext("Inventory"),
        path: "/backoffice/pharmacy/inventory",
        icon: "hero-archive-box",
        active: true
      }
    ]
  end

  defp module_breadcrumbs(HospitalManagerWeb.SequencesLive.Index, :index, _params) do
    [
      %{
        label: gettext("Sequences"),
        path: "/backoffice/admin/sequences",
        icon: "hero-hashtag",
        active: true
      }
    ]
  end

  # User auth pages
  defp module_breadcrumbs(HospitalManagerWeb.Auth.UserSettingsLive, :edit, _params) do
    [
      %{
        label: gettext("Account Settings"),
        path: "/auth/users/settings",
        icon: "hero-cog",
        active: true
      }
    ]
  end

  defp module_breadcrumbs(HospitalManagerWeb.Auth.UserProfileLive, :edit, _params) do
    [
      %{
        label: gettext("Profile"),
        path: "/auth/users/profile",
        icon: "hero-user",
        active: true
      }
    ]
  end

  # Default fallback
  defp module_breadcrumbs(_module, _action, _params), do: []

  @doc """
  Helper to create a custom breadcrumb trail.
  Useful for dynamic pages or special cases.
  """
  def custom_breadcrumbs(items) when is_list(items) do
    base_breadcrumbs() ++ items
  end
end
