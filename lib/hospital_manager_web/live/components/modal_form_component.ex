defmodule HospitalManagerWeb.Live.Components.ModalFormComponent do
  use HospitalManagerWeb, :live_component

  @moduledoc """
  A generic, reusable modal form component for Phoenix LiveView.

  This component is designed to be highly flexible and can be adapted for
  various forms throughout the application, such as creating or editing
  different types of data. It encapsulates the common logic for handling
  form validation and submission within a modal dialog.
  """

  @impl true
  def update(assigns, socket) do
    {:ok, assign(socket, assigns)}
  end

  @impl true
  def handle_event("validate", %{"item" => params}, socket) do
    changeset =
      socket.assigns.validate_changeset.(socket.assigns.item, params, socket.assigns.current_user)

    {:noreply, assign(socket, :changeset, changeset)}
  end

  def handle_event("save", %{"item" => params}, socket) do
    case socket.assigns.save_item.(socket.assigns.item, params) do
      {:ok, item} ->
        send(self(), {__MODULE__, {:saved, item}})
        {:noreply, socket}

      {:error, %Ecto.Changeset{} = changeset} ->
        {:noreply, assign(socket, changeset: changeset)}
    end
  end
end
