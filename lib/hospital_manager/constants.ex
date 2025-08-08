defmodule HospitalManager.Constants do
  @moduledoc """
  Provides useful constant values. These values can be re-used across the application.
  They are available via getter functions.
  """

  @email_regex ~r/^[A-Za-z0-9]+([._-][A-Za-z0-9]+)*@[A-Za-z0-9.-]+\.[A-Za-z]{2,}$/

  @password_regex_for_lowercase ~r/[a-z]/

  @password_regex_for_uppercase ~r/[A-Z]/

  @password_regex_for_digit ~r/\d/

  @password_regex_for_symbol ~r/[!@#$%^&*(),.?":{}|<>]/

  @word_regex ~r/^[A-Za-zĂÂÎȘȚăâîșțÄÖÜËŸÔÛçéèêëàáâäãåæçìíîïðñòóôõöùúûüýÿÆŒœÇøØ\s'-]+$/

  @pid_regex ~r/\d$/

  @phone_regex ~r/^(?:\+40|0040|0)\d{9}$/

  @postal_code_regex ~r/^\d{6}$/

  @genders_for_dropdown [
    "": "",
    Masculin: "M",
    Feminin: "F"
  ]

  @get_male_gender "M"
  @get_female_gender "F"

  @yes_no_for_dropdown [
    "": "",
    Yes: "true",
    No: "false"
  ]

  @user_roles_for_dropdown [
    "": "",
    SysAdmin: "sysadmin",
    Admin: "admin",
    Doctor: "doctor",
    Patient: "patient"
  ]

  @user_role_default_value "patient"

  @user_statuses_for_dropdown [
    "": "",
    Active: "active",
    Inactive: "inactive",
    Locked: "locked",
    Deleted: "deleted"
  ]

  @user_registration_default_status "active"
  @user_create_default_status "inactive"

  @doc """
  Returns a regular expression used for validating a person's email address.
  """
  def get_email_regex, do: @email_regex

  @doc """
  Returns a regular expression used for validating if a person's password contain at least one lowercase letter.
  """
  def get_password_regex_for_lowercase, do: @password_regex_for_lowercase

  @doc """
  Returns a regular expression used for validating if a person's password contain at least one uppercase letter.
  """
  def get_password_regex_for_uppercase, do: @password_regex_for_uppercase

  @doc """
  Returns a regular expression used for validating if a person's password contain at least one digit.
  """
  def get_password_regex_for_digit, do: @password_regex_for_digit

  @doc """
  Returns a regular expression used for validating if a person's password contain at least one special character (symbol).
  """
  def get_password_regex_for_symbol, do: @password_regex_for_symbol

  @doc """
  Returns a regular expression used for validating a person's first name or last name.
  """
  def get_word_regex, do: @word_regex

  @doc """
  Returns a regular expression used for validating the Romanian CNP.
  """
  def get_pid_regex, do: @pid_regex

  @doc """
  Returns a regular expression used for validating a Romanian phone number.
  It can start with a prefix such as `+40` or `0040`; or the digit `0`,
  followed by the actual number.
  """
  def get_phone_regex, do: @phone_regex

  @doc """
  Returns a regular expression used for validating a Romanian postal code.
  It consists of six digits, e.g. `500381`.
  """
  def get_postal_code_regex, do: @postal_code_regex

  def get_genders_for_dropdown, do: @genders_for_dropdown

  def get_male_gender, do: @get_male_gender

  def get_female_gender, do: @get_female_gender

  def get_yes_no_for_dropdown, do: @yes_no_for_dropdown

  def get_user_role_default_value, do: @user_role_default_value

  def get_user_roles_for_dropdown, do: @user_roles_for_dropdown

  def get_user_registration_default_status, do: @user_registration_default_status

  def get_user_create_default_status, do: @user_create_default_status

  def get_user_statuses_for_dropdown, do: @user_statuses_for_dropdown
end
