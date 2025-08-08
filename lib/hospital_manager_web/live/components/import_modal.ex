defmodule HospitalManagerWeb.Live.Components.ImportModal do
  use HospitalManagerWeb, :live_component

  @moduledoc """
  A generic, reusable modal LiveComponent for importing XML files in Phoenix LiveView apps.

  This component provides a consistent, user-friendly interface for file uploads, progress display, error handling, and import actions. It is designed to be used for any nomenclature or resource that requires XML import functionality, such as drugs or specialities, and can be easily integrated into any LiveView.

  Features:
  - File upload input with progress bar for each file
  - Real-time error display for upload issues
  - Customizable title and description
  - Flash message support for import status (e.g. success)
  - Cancel and submit (import) actions
  - Handles import processing and background job states (e.g., disables submit while processing)
  - Fully styled and accessible, matching the app's modal and button design

  ## Usage

  See the specialities nomenclature LiveView for example usage. Pass the required assigns for upload, event handlers, and UI text.
  """

  @doc """
  A generic modal for importing XML files, with progress, error display, and cancel/submit buttons.
  Expects:
    - upload: the upload config
    - upload_ref: the upload ref atom
    - import_processing: boolean
    - background_import_active: boolean
    - on_cancel: JS event for cancel
    - on_submit: event name for submit (default: "upload_xml")
    - title: modal title
    - description: modal description
    - flash: flash message (optional)
  """
  attr :upload, :any, required: true
  attr :upload_ref, :atom, required: true
  attr :import_processing, :boolean, default: false
  attr :background_import_active, :boolean, default: false
  attr :on_cancel, :any, required: true
  attr :on_submit, :string, default: "upload_xml"
  attr :title, :string, default: gettext("Import from XML")
  attr :description, :string, default: nil
  attr :flash, :any, default: nil

  def render(assigns) do
    ~H"""
    <div>
      <.modal id="import-modal" show on_cancel={@on_cancel}>
        <div class="p-6">
          <h2 class="text-xl font-semibold text-gray-800 mb-4">{@title}</h2>

          <%= if @description do %>
            <p class="mb-4 text-gray-600">{@description}</p>
          <% end %>

          <%= if @flash && is_map(@flash) && Map.has_key?(@flash, :status) do %>
            <div class={"mb-4 p-2 rounded text-sm " <>
              (case @flash.status do :ok -> "bg-green-100 text-green-800"; :error -> "bg-red-100 text-red-800"; _ -> "bg-blue-100 text-blue-800" end)}>
              {@flash.message}
            </div>
          <% end %>

          <form phx-submit={@on_submit} phx-change="validate_upload" class="space-y-4">
            <div>
              <.live_file_input upload={@upload} />
            </div>

            <%= if @upload do %>
              <%= for entry <- @upload.entries do %>
                <div class="mt-2">
                  <div class="flex justify-between text-sm font-medium text-gray-700">
                    <span class="truncate pr-2">{entry.client_name}</span>
                    <span>{entry.progress}%</span>
                  </div>

                  <div class="w-full bg-gray-200 rounded-full h-2.5 mt-1">
                    <div class="bg-blue-600 h-2.5 rounded-full" style={"width: #{entry.progress}%"}>
                    </div>
                  </div>

                  <%= for err <- Map.get(entry, :errors, []) do %>
                    <p class="text-red-500 text-xs mt-1">{err}</p>
                  <% end %>
                </div>
              <% end %>
            <% end %>

            <div class="flex justify-end space-x-2 pt-4">
              <button
                type="button"
                phx-click={@on_cancel}
                class="px-4 py-2 bg-gray-200 text-gray-800 rounded-md hover:bg-gray-300"
              >
                {gettext("Cancel")}
              </button>

              <button
                type="submit"
                class="bg-green-600 hover:bg-green-700 text-white font-semibold py-2 px-4 rounded-md shadow-sm disabled:opacity-50 disabled:cursor-not-allowed flex items-center"
                disabled={
                  @import_processing || @background_import_active || !@upload ||
                    Enum.empty?(@upload.entries)
                }
              >
                <%= if @import_processing && !@background_import_active do %>
                  <.icon name="hero-arrow-path" class="animate-spin -ml-1 mr-2 h-5 w-5 text-white" /> {gettext(
                    "Preparing..."
                  )}
                <% else %>
                  {gettext("Start Import")}
                <% end %>
              </button>
            </div>
          </form>
        </div>
      </.modal>
    </div>
    """
  end
end
