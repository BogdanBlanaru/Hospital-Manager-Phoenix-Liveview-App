defmodule HospitalManager.EmailsTest do
  use ExUnit.Case, async: true

  import Swoosh.TestAssertions
  alias HospitalManager.Emails

  @default_from {"HospitalManager", "noreply.hospital@zegasoftware.com"}

  defp normalize_newlines(string) do
    string
    |> String.replace(~r/\s+/, " ")
    |> String.trim()
  end

  setup do
    Application.put_env(:hospital_manager, :template_path, "priv/templates/email")

    Application.put_env(:hospital_manager, HospitalManager.Mailer,
      default_from: @default_from,
      adapter: Swoosh.Adapters.Test
    )

    :ok
  end

  describe "render_email_template/2" do
    test "renders the custom email template with the provided assigns" do
      template_name = "custom_email.html.eex"
      assigns = %{recipient: "john@test.com", message: "Hello world"}

      rendered = Emails.render_email_template(template_name, assigns)

      expected = """
      <html>
        <body>
          <p>Hello john@test.com,</p>
          <p>Hello world</p>

          <footer>
            <p>Regards,<br>Hospital Manager Team</p>
          </footer>
        </body>
      </html>
      """

      assert normalize_newlines(rendered) == normalize_newlines(expected)
    end
  end

  describe "deliver/4" do
    test "builds an email with the correct fields and delivers it" do
      recipient = "john@test.com"
      from = @default_from
      subject = "Hello"
      body = "<p>This is a test</p>"

      {:ok, email} = Emails.deliver(recipient, from, subject, body)

      recipients =
        Enum.map(email.to, fn
          {_, addr} -> addr
          addr when is_binary(addr) -> addr
        end)

      assert recipients == [recipient]
      assert email.from == from
      assert email.subject == subject
      assert email.html_body == body

      assert_email_sent(email)
    end
  end

  describe "send_custom_email/5" do
    test "renders the custom template and delivers the email" do
      recipient = "alice@test.com"
      from = @default_from
      subject = "Custom Subject"
      template_name = "custom_email.html.eex"
      assigns = %{recipient: recipient, message: "This is a custom message"}

      {:ok, email} = Emails.send_custom_email(recipient, from, subject, template_name, assigns)
      rendered_body = normalize_newlines(email.html_body)

      expected_rendered = """
      <html>
        <body>
          <p>Hello alice@test.com,</p>
          <p>This is a custom message</p>

          <footer>
            <p>Regards,<br>Hospital Manager Team</p>
          </footer>
        </body>
      </html>
      """

      assert rendered_body == normalize_newlines(expected_rendered)

      assert_email_sent(email)
    end
  end
end
