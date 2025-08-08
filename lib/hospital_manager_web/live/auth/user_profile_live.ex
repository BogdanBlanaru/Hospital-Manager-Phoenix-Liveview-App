defmodule HospitalManagerWeb.Auth.UserProfileLive do
  use HospitalManagerWeb, :live_view

  alias HospitalManager.Accounts
  alias HospitalManager.Utils.BreadcrumbHelper

  @impl true
  def mount(params, _session, socket) do
    user = socket.assigns.current_user
    changeset = Accounts.change_user_profile(user)

    socket =
      socket
      |> BreadcrumbHelper.assign_breadcrumbs(__MODULE__, :edit, params)

    socket =
      socket
      |> assign(:profile_form, to_form(changeset))

    {:ok, socket}
  end

  @impl true
  def handle_params(params, _url, socket) do
    socket =
      BreadcrumbHelper.assign_breadcrumbs(
        socket,
        __MODULE__,
        :edit,
        params
      )

    {:noreply, socket}
  end

  @impl true
  def handle_event("validate_profile", %{"user" => user_params}, socket) do
    profile_changeset =
      socket.assigns.current_user
      |> Accounts.change_user_profile(user_params)
      |> Map.put(:action, :validate)

    {:noreply, assign(socket, :profile_form, to_form(profile_changeset))}
  end

  def handle_event("update_profile", %{"user" => user_params}, socket) do
    user = socket.assigns.current_user

    case Accounts.update_user_profile(user, user_params, nil) do
      {:ok, updated_user} ->
        profile_changeset = Accounts.change_user_profile(updated_user)

        {:noreply,
         socket
         |> put_flash(:info, gettext("Profile updated successfully."))
         |> assign(:profile_form, to_form(profile_changeset))
         |> redirect(to: ~p"/")}

      {:error, changeset} ->
        {:noreply,
         socket
         |> put_flash(:error, dgettext("errors", "Profile failed to update."))
         |> assign(:profile_form, to_form(changeset))}
    end
  end
end
