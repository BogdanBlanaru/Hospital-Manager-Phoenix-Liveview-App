defmodule HospitalManagerWeb.HospitalisationLive.Show.TreatmentTab do
  @moduledoc """
  A LiveComponent responsible for displaying the treatment and medication details
  for a specific hospitalisation record.

  This module renders the list of prescribed medications, their dosage, frequency,
  duration, and current status (e.g., active, ongoing, finished). It includes
  helper functions for styling status badges.
  """

  use HospitalManagerWeb, :live_component
  use Gettext, backend: HospitalManagerWeb.Gettext

  defp status_badge(assigns) do
    ~H"""
    <span class={[
      "inline-flex items-center px-3 py-1 rounded-full text-xs font-medium leading-4",
      case @status do
        :active -> "bg-green-100 text-green-800"
        :ongoing -> "bg-blue-100 text-blue-800"
        :finished -> "bg-gray-100 text-gray-800"
        _ -> "bg-yellow-100 text-yellow-800"
      end
    ]}>
      {Phoenix.Naming.humanize(@status)}
    </span>
    """
  end
end
