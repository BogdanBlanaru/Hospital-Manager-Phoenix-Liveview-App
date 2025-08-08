defmodule HospitalManagerWeb.HospitalisationLive.Show.OverviewTab do
  @moduledoc """
  A LiveComponent presenting a summarized overview of a patient's hospitalisation.

  This module is designed to display key hospitalisation details such as the
  admission number, admission date, hospitalisation type, and the assigned department.
  It also includes information about the current attending physician.
  It utilizes a `detail_item` helper for consistent formatting of displayed details.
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
