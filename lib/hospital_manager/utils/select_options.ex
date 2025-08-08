defmodule HospitalManager.Utils.SelectOptions do
  @moduledoc """
  Centralizes the definition and translation of options for form select inputs.
  """
  use Gettext, backend: HospitalManagerWeb.Gettext

  @doc """
  Returns a translated keyword list for pharmacy store options.
  """
  def translated_store_options do
    [
      {gettext("Pharmacy"), "Pharmacy"},
      {gettext("Main Warehouse"), "Main Warehouse"},
      {gettext("Emergency Kit"), "Emergency Kit"}
    ]
    |> Enum.sort()
  end

  @doc """
  Returns a translated keyword list for unit of measure (UoM) options.
  """
  def translated_uom_options do
    [
      {gettext("PCS"), "PCS"},
      {gettext("VIAL"), "VIAL"},
      {gettext("BOX"), "BOX"},
      {gettext("TABLET"), "TABLET"},
      {gettext("ML"), "ML"},
      {gettext("MG"), "MG"},
      {gettext("BUC"), "BUC"},
      {gettext("FLACON"), "FLACON"}
    ]
    |> Enum.sort()
  end

  @doc """
  Returns a translated keyword list for inventory item type options.
  """
  def translated_type_options do
    [
      {gettext("Drug"), "drug"},
      {gettext("Medical Supplies"), "medical_supplies"}
    ]
    |> Enum.sort()
  end

  @doc """
  Returns a translated keyword list for laboratory service type options.
  The format is [{value, label}, ...].
  """
  def translated_laboratory_service_type_options do
    [
      {1, gettext("Laboratory tests")},
      {2, gettext("Radiology")},
      {3, gettext("Functional explorations")},
      {7, gettext("Pathological anatomy")}
    ]
    |> Enum.sort_by(&elem(&1, 1))
  end

  @doc """
  Returns the translated label for a single laboratory service type value.
  """
  def laboratory_service_type_label(value) do
    options = translated_laboratory_service_type_options()

    case Enum.find(options, fn {v, _label} -> v == value end) do
      {_value, label} -> label
      nil -> gettext("N/A")
    end
  end

  @doc """
  Returns a translated keyword list for medication log type options.
  """
  def translated_medication_log_type_options do
    [
      {gettext("Standard"), "Standard"},
      {gettext("Emergency"), "Emergency"},
      {gettext("Discharge"), "Discharge"}
    ]
    |> Enum.sort()
  end

  @doc """
  Returns a translated keyword list for medication log status options.
  """
  def translated_medication_log_status_options do
    [
      {gettext("Draft"), "Draft"},
      {gettext("Issued"), "Issued"},
      {gettext("Completed"), "Completed"},
      {gettext("Cancelled"), "Cancelled"}
    ]
    |> Enum.sort()
  end

  @doc """
  Returns a translated keyword list for hospitalisation diagnosis type options.
  """
  def translated_diagnosis_type_options do
    [
      {gettext("Internal"), "internal"},
      {gettext("Principal"), "principal"},
      {gettext("Principal 2"), "principal_2"},
      {gettext("Discharge"), "discharge"},
      {gettext("72 Hour"), "72_hour"},
      {gettext("Secondary"), "secondary"}
    ]
  end

  @doc """
  Returns a translated keyword list for lab test status options.
  """
  def translated_lab_test_status_options do
    [
      {gettext("Created"), "Creata"},
      {gettext("With Result"), "Cu rezultat"},
      {gettext("Cancelled"), "Anulata"}
    ]
    |> Enum.sort()
  end

  @doc """
  Returns a translated keyword list for lab test contract options.
  """
  def translated_lab_test_contract_options do
    [
      {gettext("IDS"), "IDS"},
      {gettext("Private"), "Privat"},
      {gettext("CNAS"), "CNAS"}
    ]
    |> Enum.sort()
  end

  @doc """
  Returns a translated keyword list for predefined lab test packages.
  """
  def translated_lab_test_package_options do
    [
      {gettext("Cardiology Package"), "Pachet Cardiologie"},
      {gettext("Diabetes Package"), "Pachet Diabet"},
      {gettext("Liver Package"), "Pachet Hepatic"},
      {gettext("Kidney Package"), "Pachet Renal"},
      {gettext("Thyroid Package"), "Pachet Tiroida"}
    ]
    |> Enum.sort()
  end
end
