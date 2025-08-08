defmodule HospitalManager.CommonValidatorsTest do
  alias HospitalManager.AccountsFixtures
  use HospitalManager.DataCase

  alias HospitalManager.CommonValidators

  import HospitalManager.CommonValidatorsFixtures

  describe "validate_email_format/1" do
    test "returns a valid changeset if the email is correctly formatted" do
      %Ecto.Changeset{} =
        changeset =
        user_changeset_fixture(%{email: AccountsFixtures.unique_user_email()}, [:email])
        |> CommonValidators.validate_email_format()

      assert changeset.valid?
    end

    @invalid_emails [
      {".user@example.com", "has a leading dot"},
      {"user.@example.com", "has a trailing dot"},
      {"user..name@example.com", "has consecutive dots"},
      {"userexample.com", "is missing '@' symbol"},
      {"user@", "is missing domain"}
    ]

    Enum.each(@invalid_emails, fn {invalid_email, description} ->
      test "returns a changeset with errors if the email #{description}" do
        %Ecto.Changeset{} =
          changeset =
          user_changeset_fixture(%{email: unquote(invalid_email)}, [:email])
          |> CommonValidators.validate_email_format()

        refute changeset.valid?
        assert %{email: ["must be a valid email format"]} = errors_on(changeset)
      end
    end)
  end

  describe "validate_password_format/1" do
    test "returns a valid changeset if the password is correctly formatted" do
      %Ecto.Changeset{} =
        changeset =
        user_changeset_fixture(%{password: AccountsFixtures.valid_user_password()}, [:password])
        |> CommonValidators.validate_password_format()

      assert changeset.valid?
    end

    @invalid_passwords [
      {"INVALIDPASSWORD123!", "must contain at least one lowercase letter"},
      {"invalidpassword123!", "must contain at least one uppercase letter"},
      {"InvalidPassword!", "must contain at least one digit"},
      {"InvalidPassword123", "must contain at least one special character"}
    ]

    Enum.each(@invalid_passwords, fn {invalid_password, description} ->
      test "returns a changeset with errors - the password #{description}" do
        %Ecto.Changeset{} =
          changeset =
          user_changeset_fixture(%{password: unquote(invalid_password)}, [:password])
          |> CommonValidators.validate_password_format()

        refute changeset.valid?
        assert %{password: [unquote(description)]} = errors_on(changeset)
      end
    end)
  end

  describe "validate_name/2" do
    test "returns a valid changeset if the first name is valid" do
      %Ecto.Changeset{} =
        changeset =
        user_changeset_fixture(%{first_name: AccountsFixtures.valid_first_name()}, [:first_name])
        |> CommonValidators.validate_name(:first_name)

      assert changeset.valid?
    end

    test "returns a valid changeset if the last name is valid" do
      %Ecto.Changeset{} =
        changeset =
        user_changeset_fixture(%{last_name: AccountsFixtures.valid_last_name()}, [:last_name])
        |> CommonValidators.validate_name(:last_name)

      assert changeset.valid?
    end

    @invalid_names [
      {:first_name, "Ze", "should be at least 3 character(s)"},
      {:first_name, String.duplicate("A", 101), "should be at most 100 character(s)"},
      {:first_name, "Zega@", "can contain only letters, dashes and spaces"},
      {:first_name, "", "can't be blank"},
      {:last_name, "ha", "should be at least 3 character(s)"},
      {:last_name, String.duplicate("A", 101), "should be at most 100 character(s)"},
      {:last_name, "@Software", "can contain only letters, dashes and spaces"},
      {:last_name, "", "can't be blank"}
    ]

    for {field, value, description} <- @invalid_names do
      test "returns a changeset with errors - #{Atom.to_string(field)} #{description}" do
        changeset =
          user_changeset_fixture(%{unquote(field) => unquote(value)}, [unquote(field)])
          |> CommonValidators.validate_name(unquote(field))

        refute changeset.valid?
        assert %{unquote(field) => [unquote(description)]} = errors_on(changeset)
      end
    end
  end

  # describe "validate_pid/2" do
  #   test "returns a valid changeset if the cnp is correct" do
  #     %Ecto.Changeset{} =
  #       changeset =
  #       user_changeset_fixture(%{pid: AccountsFixtures.generate_random_pid()}, [:pid])
  #       |> CommonValidators.validate_pid(validate_pid: false)

  #     assert changeset.valid?
  #   end

  #   test "returns a changeset with errors if the cnp is incorrect" do
  #     valid_pid = AccountsFixtures.generate_random_pid()
  #     invalid_pid = "6" <> String.slice(valid_pid, 1..12)

  #     %Ecto.Changeset{} =
  #       changeset =
  #       user_changeset_fixture(%{pid: invalid_pid}, [:pid])
  #       |> CommonValidators.validate_pid(validate_pid: false)

  #     assert not changeset.valid?
  #     assert %{pid: ["must be a valid cnp"]} = errors_on(changeset)
  #   end
  # end

  # describe "validate_gender/1" do
  #   test "returns a valid changeset if gender is provided and valid" do
  #     %Ecto.Changeset{} =
  #       changeset =
  #       user_changeset_fixture(%{gender: AccountsFixtures.valid_gender()}, [:gender])
  #       |> CommonValidators.validate_gender()

  #     assert changeset.valid?
  #   end
  # end

  # describe "validate_phone/1" do
  #   @valid_phones [
  #     "0123456789",
  #     "0040123456789",
  #     AccountsFixtures.valid_phone()
  #   ]

  #   for valid_phone <- @valid_phones do
  #     test "returns a valid changeset if phone #{valid_phone} is correctly formatted" do
  #       changeset =
  #         user_changeset_fixture(%{phone: unquote(valid_phone)}, [:phone])
  #         |> CommonValidators.validate_phone()

  #       assert changeset.valid?
  #     end
  #   end

  #   @invalid_phones [
  #     {nil, "can't be blank"},
  #     {"1234567890908", "must have the following pattern: (0|+40|0040)123456789"}
  #   ]

  #   for {invalid_phone, description} <- @invalid_phones do
  #     test "returns a changeset with errors - phone #{description}" do
  #       changeset =
  #         user_changeset_fixture(%{phone: unquote(invalid_phone)}, [:phone])
  #         |> CommonValidators.validate_phone()

  #       refute changeset.valid?
  #       assert %{phone: [unquote(description)]} = errors_on(changeset)
  #     end
  #   end
  # end

  # describe "validate_address/1" do
  #   test "returns a valid changeset when address is provided" do
  #     %Ecto.Changeset{} =
  #       changeset =
  #       user_changeset_fixture(%{address: AccountsFixtures.valid_address()}, [:address])
  #       |> CommonValidators.validate_address()

  #     assert changeset.valid?
  #   end

  #   test "returns a changeset with errors if address is missing" do
  #     %Ecto.Changeset{} =
  #       changeset =
  #       user_changeset_fixture(%{address: nil}, [:address])
  #       |> CommonValidators.validate_address()

  #     refute changeset.valid?
  #     assert %{address: ["can't be blank"]} = errors_on(changeset)
  #   end
  # end

  # describe "validate_city/1" do
  #   test "returns a valid changeset when city is provided" do
  #     %Ecto.Changeset{} =
  #       changeset =
  #       user_changeset_fixture(%{city: AccountsFixtures.valid_city()}, [:city])
  #       |> CommonValidators.validate_city()

  #     assert changeset.valid?
  #   end

  #   test "returns a changeset with errors if city is missing" do
  #     %Ecto.Changeset{} =
  #       changeset =
  #       user_changeset_fixture(%{city: nil}, [:city])
  #       |> CommonValidators.validate_city()

  #     refute changeset.valid?
  #     assert %{city: ["can't be blank"]} = errors_on(changeset)
  #   end
  # end

  # describe "validate_county/1" do
  #   test "returns a valid changeset when county is provided" do
  #     %Ecto.Changeset{} =
  #       changeset =
  #       user_changeset_fixture(%{county: AccountsFixtures.valid_county()}, [:county])
  #       |> CommonValidators.validate_county()

  #     assert changeset.valid?
  #   end

  #   test "returns a changeset with errors if county is missing" do
  #     %Ecto.Changeset{} =
  #       changeset =
  #       user_changeset_fixture(%{county: nil}, [:county])
  #       |> CommonValidators.validate_county()

  #     refute changeset.valid?
  #     assert %{county: ["can't be blank"]} = errors_on(changeset)
  #   end
  # end

  # describe "validate_postal_code/1" do
  #   test "returns a valid changeset when postal code is valid" do
  #     %Ecto.Changeset{} =
  #       changeset =
  #       user_changeset_fixture(%{postal_code: AccountsFixtures.valid_postal_code()}, [
  #         :postal_code
  #       ])
  #       |> CommonValidators.validate_postal_code()

  #     assert changeset.valid?
  #   end

  #   @invalid_postal_codes [
  #     {"12345", "must contain exactly six digits"},
  #     {"1234567", "must contain exactly six digits"},
  #     {"1234AB", "must contain exactly six digits"}
  #   ]

  #   for {invalid_postal_code, description} <- @invalid_postal_codes do
  #     test "returns a changeset with errors - postal code #{invalid_postal_code} is invalid" do
  #       changeset =
  #         user_changeset_fixture(%{postal_code: unquote(invalid_postal_code)}, [:postal_code])
  #         |> CommonValidators.validate_postal_code()

  #       refute changeset.valid?
  #       assert %{postal_code: [unquote(description)]} = errors_on(changeset)
  #     end
  #   end
  # end
end
