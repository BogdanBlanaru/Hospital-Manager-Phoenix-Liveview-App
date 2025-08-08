defmodule HospitalManager.AccountsFixtures do
  @moduledoc """
  This module defines test helpers for creating
  entities via the `HospitalManager.Accounts` context.
  """

  alias HospitalManager.Constants
  alias HospitalManager.Utils.UserUtils

  def unique_user_email, do: "user#{System.unique_integer()}@example.com"
  def valid_user_password, do: "ValidPassword123%"
  def valid_user_confirm_password, do: "ValidPassword123%"
  def valid_first_name, do: "Zega"
  def valid_last_name, do: "Software"
  def valid_pid, do: generate_random_pid()
  def valid_gender, do: UserUtils.extract_gender_from_pid(valid_pid())
  def valid_phone, do: "+40123456789"
  def valid_address, do: "Str. Rozelor, Nr. 1"
  def valid_city, do: "Brasov"
  def valid_county, do: "Brasov"
  def valid_postal_code, do: "500381"

  def valid_user_attributes(attrs \\ %{}) do
    new_attrs =
      Enum.into(attrs, %{
        email: unique_user_email(),
        password: valid_user_password(),
        confirm_password: valid_user_confirm_password(),
        first_name: valid_first_name(),
        last_name: valid_last_name(),
        pid: valid_pid(),
        gender: valid_gender(),
        phone: valid_phone(),
        address: valid_address(),
        city: valid_city(),
        county: valid_county(),
        postal_code: valid_postal_code()
      })

    Map.put(new_attrs, :gender, UserUtils.extract_gender_from_pid(new_attrs.pid))
  end

  def user_fixture(attrs \\ %{}) do
    {:ok, user} =
      attrs
      |> Map.put_new(:role, Constants.get_user_role_default_value())
      |> Map.put_new(:status, Constants.get_user_registration_default_status())
      |> valid_user_attributes()
      |> HospitalManager.Accounts.register_user()

    user
  end

  def valid_profile_attributes(attrs \\ %{}) do
    Map.merge(
      %{
        first_name: valid_first_name(),
        last_name: valid_last_name()
        # phone: valid_phone(),
        # address: valid_address(),
        # city: valid_city(),
        # county: valid_county(),
        # postal_code: valid_postal_code()
      },
      attrs
    )
  end

  def extract_user_token(fun) do
    {:ok, captured_email} = fun.(&"[TOKEN]#{&1}[TOKEN]")
    [_, token | _] = String.split(captured_email.html_body, "[TOKEN]")
    token
  end

  @control_weights [2, 7, 9, 1, 4, 6, 3, 5, 8, 2, 7, 9]

  def generate_random_pid do
    sex_digit = Enum.random([1, 2])
    birth_year = Enum.random(1900..1999)
    birth_month = Enum.random(1..12)
    birth_day = Enum.random(1..28)
    county_code = Enum.random(1..52)
    order_number = Enum.random(1..999)

    pid_year = String.pad_leading(Integer.to_string(rem(birth_year, 100)), 2, "0")
    pid_month = String.pad_leading(Integer.to_string(birth_month), 2, "0")
    pid_day = String.pad_leading(Integer.to_string(birth_day), 2, "0")
    pid_county = String.pad_leading(Integer.to_string(county_code), 2, "0")
    pid_order_number = String.pad_leading(Integer.to_string(order_number), 3, "0")

    partial_pid = "#{sex_digit}#{pid_year}#{pid_month}#{pid_day}#{pid_county}#{pid_order_number}"

    control_digit = calculate_control_digit(partial_pid)

    "#{partial_pid}#{control_digit}"
  end

  defp calculate_control_digit(partial_pid) do
    pid_digits = String.graphemes(partial_pid) |> Enum.map(&String.to_integer/1)

    sum =
      Enum.zip(pid_digits, @control_weights)
      |> Enum.map(fn {digit, weight} -> digit * weight end)
      |> Enum.sum()

    case rem(sum, 11) do
      10 -> 1
      x -> x
    end
  end
end
