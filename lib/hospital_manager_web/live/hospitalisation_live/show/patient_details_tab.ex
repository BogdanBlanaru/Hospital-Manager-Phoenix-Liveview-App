defmodule HospitalManagerWeb.HospitalisationLive.Show.PatientDetailsTab do
  @moduledoc """
  A LiveComponent dedicated to displaying detailed personal and administrative
  information about a patient within a hospitalisation record.

  This module provides a structured way to present patient data such as full name,
  personal numeric code (CNP), date of birth, gender, address, and contact number.
  It includes a `detail_item` helper for consistent rendering of label-value pairs.
  """

  use HospitalManagerWeb, :live_component
  use Gettext, backend: HospitalManagerWeb.Gettext

  defp detail_item(assigns) do
    ~H"""
    <div class="py-3 sm:grid sm:grid-cols-3 sm:gap-4">
      <dt class="text-sm font-medium text-gray-500">{@label}</dt>

      <dd class="mt-1 text-sm text-gray-900 sm:mt-0 sm:col-span-2">{render_slot(@inner_block)}</dd>
    </div>
    """
  end
end
