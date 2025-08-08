defmodule HospitalManager.Accounts.UserNotifier do
  @moduledoc """
  Provides functions which facilitate user notifications.
  """

  alias HospitalManager.Emails
  use Gettext, backend: HospitalManagerWeb.Gettext

  @doc """
  Deliver instructions to confirm account.
  """
  def deliver_confirmation_instructions(user, url) do
    subject = dgettext("emails", "Confirmation instructions")

    body =
      dgettext(
        "emails",
        """
        ==============================

        Hi %{email},

        You can confirm your account by visiting the URL below:

        %{url}

        If you didn't create an account with us, please ignore this.

        ==============================
        """,
        email: user.email,
        url: url
      )

    Emails.deliver(user.email, subject, body)
  end

  @doc """
  Deliver instructions to reset a user password.
  """
  def deliver_reset_password_instructions(user, url) do
    subject = dgettext("emails", "Reset password instructions")

    body =
      dgettext(
        "emails",
        """
        ==============================

        Hi %{email},

        You can reset your password by visiting the URL below:

        %{url}

        If you didn't request this change, please ignore this.

        ==============================
        """,
        email: user.email,
        url: url
      )

    Emails.deliver(user.email, subject, body)
  end

  @doc """
  Deliver instructions to update a user email.
  """
  def deliver_update_email_instructions(user, url) do
    subject = dgettext("emails", "Update email instructions")

    body =
      dgettext(
        "emails",
        """
        ==============================

        Hi %{email},

        You can change your email by visiting the URL below:

        %{url}

        If you didn't request this change, please ignore this.

        ==============================
        """,
        email: user.email,
        url: url
      )

    Emails.deliver(user.email, subject, body)
  end
end
