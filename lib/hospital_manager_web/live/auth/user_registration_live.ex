defmodule HospitalManagerWeb.Auth.UserRegistrationLive do
  use HospitalManagerWeb, :live_view

  alias HospitalManager.Accounts
  alias HospitalManager.Accounts.User
  alias HospitalManager.Constants

  def render(assigns) do
    ~H"""
    <div class="mx-auto max-w-sm">
      <.header class="text-center">
        {gettext("Register for an account")}
        <:subtitle>
          {gettext("Already registered?")}
          <.link navigate={~p"/auth/users/log_in"} class="font-semibold text-brand hover:underline">
            {gettext("Log in")}
          </.link>
          {gettext("to your account now.")}
        </:subtitle>
      </.header>

      <.simple_form
        for={@form}
        id="registration_form"
        phx-submit="save"
        phx-change="validate"
        phx-trigger-action={if @trigger_submit, do: "true", else: nil}
        action={~p"/auth/users/log_in?_action=registered"}
        method="post"
      >
        <%= if @trigger_submit do %>
          <input type="hidden" name="user[email]" value={@form[:email].value} />
          <input type="hidden" name="user[password]" value={@form[:password].value} />
        <% end %>
        <.error :if={@check_errors}>
          {dgettext("errors", "Oops, something went wrong! Please check the errors below.")}
        </.error>

        <.input field={@form[:email]} type="email" label={gettext("Email")} />
        <.input field={@form[:password]} type="password" label={gettext("Password")} />
        <.input
          field={@form[:password_confirmation]}
          type="password"
          label={gettext("Confirm Password")}
        />
        <.input field={@form[:first_name]} type="text" label={gettext("First Name")} />
        <.input field={@form[:last_name]} type="text" label={gettext("Last Name")} />
        
    <!-- Hidden input for the raw gender value -->
        <.input field={@form[:gender]} type="text" label="" style="display: none;" />

        <:actions>
          <.button phx-disable-with={gettext("Creating account...")} class="w-full">
            {gettext("Create an account")}
          </.button>
        </:actions>
      </.simple_form>
    </div>
    """
  end

  def mount(_params, _session, socket) do
    changeset = Accounts.change_user_registration(%User{})

    socket =
      socket
      |> assign(trigger_submit: false, check_errors: false, registered_user: nil)
      |> assign_form(changeset)

    {:ok, socket, temporary_assigns: [form: nil]}
  end

  def handle_event("save", %{"user" => user_params}, socket) do
    user_params =
      user_params
      |> Map.put_new("role", Constants.get_user_role_default_value())
      |> Map.put_new("status", Constants.get_user_registration_default_status())

    case Accounts.register_user(user_params) do
      {:ok, user} ->
        {:ok, _} =
          Accounts.deliver_user_confirmation_instructions(
            user,
            &url(~p"/auth/users/confirm/#{&1}")
          )

        changeset = Accounts.change_user_registration(user)
        {:noreply, socket |> assign_form(changeset) |> assign(trigger_submit: true)}

      {:error, %Ecto.Changeset{} = changeset} ->
        {:noreply, socket |> assign(check_errors: true) |> assign_form(changeset)}
    end
  end

  def handle_event("validate", %{"user" => user_params}, socket) do
    changeset =
      %User{}
      |> Accounts.change_user_registration(user_params)
      |> Map.put(:action, :validate)

    {:noreply, assign_form(socket, changeset)}
  end

  defp assign_form(socket, %Ecto.Changeset{} = changeset) do
    form = to_form(changeset, as: "user")

    if changeset.valid? do
      assign(socket, form: form, check_errors: false)
    else
      assign(socket, form: form)
    end
  end
end
