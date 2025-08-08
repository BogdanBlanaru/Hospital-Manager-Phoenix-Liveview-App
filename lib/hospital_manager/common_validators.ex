defmodule HospitalManager.CommonValidators do
  @moduledoc """
  Provides reusable changeset validators.
  """

  import Ecto.Changeset
  import HospitalManager.Constants
  import ValidatorsRo

  alias HospitalManager.Utils.DataConverter

  use Gettext, backend: HospitalManagerWeb.Gettext
  @control_seq 753_217_532

  def validate_email(changeset, opts) do
    changeset
    |> validate_required([:email])
    |> validate_length(:email, max: 160)
    |> validate_email_format()
    |> maybe_validate_unique_email(opts)
  end

  def validate_password(changeset, opts) do
    changeset
    |> validate_required([:password])
    |> validate_length(:password, min: 12, max: 72)
    |> validate_password_format()
    |> maybe_hash_password(opts)
  end

  def validate_name(changeset, name) do
    changeset
    |> validate_required([name])
    |> validate_length(name, min: 3, max: 100)
    |> validate_format(name, get_word_regex(),
      message: dgettext("errors", "can contain only letters, dashes and spaces")
    )
  end

  def validate_pid(changeset, opts) do
    changeset
    |> validate_required([:pid])
    |> validate_length(:pid, is: 13)
    |> validate_format(:pid, get_pid_regex(),
      message: dgettext("errors", "must contain exactly 13 digits")
    )
    |> maybe_validate_cnp(:pid)
    |> maybe_validate_unique_pid(opts)
  end

  def validate_gender(changeset) do
    changeset
    |> maybe_validate_gender(:gender)
  end

  def validate_phone(changeset) do
    changeset
    |> validate_required([:phone])
    |> validate_format(
      :phone,
      get_phone_regex(),
      message: dgettext("errors", "must have the following pattern: (0|+40|0040)123456789")
    )
  end

  def validate_address(changeset) do
    changeset
    |> validate_required([:address])
  end

  def validate_city(changeset) do
    changeset
    |> validate_required([:city])
  end

  def validate_county(changeset) do
    changeset
    |> validate_required([:county])
  end

  def validate_postal_code(changeset) do
    changeset
    |> validate_format(:postal_code, get_postal_code_regex(),
      message: dgettext("errors", "must contain exactly six digits")
    )
  end

  def validate_email_format(changeset) do
    changeset
    |> validate_format(:email, get_email_regex(),
      message: dgettext("errors", "must be a valid email format")
    )
  end

  def validate_password_format(changeset) do
    changeset
    |> validate_format(:password, get_password_regex_for_lowercase(),
      message: dgettext("errors", "must contain at least one lowercase letter")
    )
    |> validate_format(:password, get_password_regex_for_uppercase(),
      message: dgettext("errors", "must contain at least one uppercase letter")
    )
    |> validate_format(:password, get_password_regex_for_digit(),
      message: dgettext("errors", "must contain at least one digit")
    )
    |> validate_format(:password, get_password_regex_for_symbol(),
      message: dgettext("errors", "must contain at least one special character")
    )
  end

  defp maybe_hash_password(changeset, opts) do
    hash_password? = Keyword.get(opts, :hash_password, true)
    password = get_change(changeset, :password)

    if hash_password? && password && changeset.valid? do
      changeset
      # If using Bcrypt, then further validate it is at most 72 bytes long
      |> validate_length(:password, max: 72, count: :bytes)
      # Hashing could be done with `Ecto.Changeset.prepare_changes/2`, but that
      # would keep the database transaction open longer and hurt performance.
      |> put_change(:hashed_password, Bcrypt.hash_pwd_salt(password))
      |> delete_change(:password)
    else
      changeset
    end
  end

  defp maybe_validate_unique_email(changeset, opts) do
    if Keyword.get(opts, :validate_email, true) do
      changeset
      |> unsafe_validate_unique(:email, HospitalManager.Repo)
      |> unique_constraint(:email)
    else
      changeset
    end
  end

  defp maybe_validate_cnp(changeset, field) when is_atom(field) do
    maybe_validate_field(changeset, field, fn _, value ->
      if safe_valid_cnp?(value) do
        []
      else
        [{field, dgettext("errors", "must be a valid cnp")}]
      end
    end)
  end

  defp safe_valid_cnp?(pid) when is_binary(pid) do
    case pid do
      <<first::utf8, _rest::binary>> when first in [?1, ?2, ?3, ?4, ?5, ?6] ->
        valid_cnp?(pid)

      _ ->
        false
    end
  end

  defp maybe_validate_unique_pid(changeset, opts) do
    if Keyword.get(opts, :validate_pid, true) do
      changeset
      |> unsafe_validate_unique(:pid, HospitalManager.Repo)
      |> unique_constraint(:pid)
    else
      changeset
    end
  end

  defp maybe_validate_gender(changeset, field) when is_atom(field) do
    maybe_validate_field(changeset, field, fn _, value ->
      if in_genders_field?(value),
        do: [],
        else: [{field, ~s(must be either "#{get_male_gender()}" or "#{get_female_gender()}")}]
    end)
  end

  defp in_genders_field?(value) do
    value in [get_male_gender(), get_female_gender()]
  end

  defp maybe_validate_field(changeset, field, fun) do
    case get_field(changeset, field) do
      nil ->
        changeset

      _ ->
        validate_change(changeset, field, fun)
    end
  end

  def validate_tin(changeset, field) do
    maybe_validate_field(changeset, field, fn field, value ->
      if valid_tin?(value) do
        []
      else
        [{field, dgettext("errors", "is not a valid TIN")}]
      end
    end)
  end

  defp valid_tin?(tin) do
    tin
    |> to_valid_integer_for_tin()
    |> do_tin_algorithm()
  end

  defp to_valid_integer_for_tin(tin) when is_integer(tin), do: tin

  defp to_valid_integer_for_tin(tin) when is_binary(tin) do
    tin
    |> String.upcase()
    |> strip_ro_prefix()
    |> DataConverter.to_integer()
  end

  defp to_valid_integer_for_tin(_other), do: nil

  defp strip_ro_prefix("RO" <> rest), do: rest
  defp strip_ro_prefix(other), do: other

  defp do_tin_algorithm(nil), do: false

  defp do_tin_algorithm(tin) when is_integer(tin) do
    digits = Integer.to_string(tin)

    if byte_size(digits) < 2 or byte_size(digits) > 10 do
      false
    else
      control_digit = rem(tin, 10)
      tin_rest = div(tin, 10)

      sum = compute_sum(tin_rest, @control_seq, 0)
      check = rem(sum * 10, 11)
      check = if check == 10, do: 0, else: check

      control_digit == check
    end
  end

  defp compute_sum(0, _v, acc), do: acc

  defp compute_sum(tin, v, acc) when tin > 0 do
    digit = rem(tin, 10)
    v_digit = rem(v, 10)
    tin_rest = div(tin, 10)
    v_rest = div(v, 10)

    compute_sum(tin_rest, v_rest, acc + digit * v_digit)
  end
end
