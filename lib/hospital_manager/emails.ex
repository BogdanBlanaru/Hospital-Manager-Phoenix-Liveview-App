defmodule HospitalManager.Emails do
  @moduledoc """
  Module responsible for handling email-related functionality.

  This module provides functions to send custom emails to recipients, ensuring that email content is properly rendered
  using predefined templates and delivered via the application’s mailer.
  """
  import Swoosh.Email
  alias HospitalManager.Mailer

  # Send a custom email to a recipient or list of recipients
  def send_custom_email(recipients, from \\ default_sender(), subject, template_name, assigns)

  def send_custom_email(recipients, from, subject, template_name, assigns)
      when is_list(recipients) do
    Enum.each(recipients, fn recipient ->
      updated_assigns = Map.put(assigns, :recipient, recipient)
      rendered_body = render_email_template(template_name, updated_assigns)
      deliver(recipient, from, subject, rendered_body)
    end)
  end

  def send_custom_email(recipient, from, subject, template_name, assigns)
      when is_binary(recipient) do
    updated_assigns = Map.put(assigns, :recipient, recipient)
    rendered_body = render_email_template(template_name, updated_assigns)
    deliver(recipient, from, subject, rendered_body)
  end

  # Render the email body using the provided data
  def render_email_template(template_name, assigns) do
    template_path = Application.get_env(:hospital_manager, :template_path)
    full_template_path = Path.join(template_path, template_name)
    template = File.read!(full_template_path)
    EEx.eval_string(template, assigns: assigns)
  end

  # Delivers the email using the application mailer.
  def deliver(recipient, from \\ default_sender(), subject, body) do
    email =
      new()
      |> to(recipient)
      |> from(from)
      |> subject(subject)
      |> html_body(body)

    with {:ok, _metadata} <- Mailer.deliver(email) do
      {:ok, email}
    end
  end

  # Fetch default sender from runtime configuration
  defp default_sender do
    Application.fetch_env!(:hospital_manager, HospitalManager.Mailer)[:default_from]
  end
end
