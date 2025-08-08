defmodule HospitalManager.Accounts.User do
  @moduledoc """
  Defines a `User` struct.
  """

  use Ecto.Schema
  import Ecto.Changeset
  import HospitalManager.CommonValidators

  use Gettext, backend: HospitalManagerWeb.Gettext

  schema "users" do
    field :email, :string
    field :password, :string, virtual: true, redact: true
    field :password_confirmation, :string, virtual: true, redact: true
    field :hashed_password, :string, redact: true
    field :current_password, :string, virtual: true, redact: true
    field :first_name, :string
    field :last_name, :string
    field :role, :string
    field :status, :string
    field :locale, :string, default: "en"
    field :confirmed_at, :utc_datetime

    # Auditable fields; can't use `HospitalManager.Utils.Auditable` here
    # because it would create a circular dependency
    belongs_to :inserted_by, __MODULE__, foreign_key: :inserted_by_id, type: :id
    belongs_to :updated_by, __MODULE__, foreign_key: :updated_by_id, type: :id

    timestamps(type: :utc_datetime)
  end

  @doc """
  A user changeset for registration.

  It is important to validate the length of both email and password.
  Otherwise databases may truncate the email without warnings, which
  could lead to unpredictable or insecure behaviour. Long passwords may
  also be very expensive to hash for certain algorithms.

  ## Options

    * `:hash_password` - Hashes the password so it can be stored securely
      in the database and ensures the password field is cleared to prevent
      leaks in the logs. If password hashing is not needed and clearing the
      password field is not desired (like when using this changeset for
      validations on a LiveView form), this option can be set to `false`.
      Defaults to `true`.

    * `:validate_email` - Validates the uniqueness of the email, in case
      you don't want to validate the uniqueness of the email (like when
      using this changeset for validations on a LiveView form before
      submitting the form), this option can be set to `false`.
      Defaults to `true`.
  """
  def registration_changeset(user, attrs, opts \\ []) do
    user
    |> cast(attrs, [
      :email,
      :password,
      :password_confirmation,
      :first_name,
      :last_name,
      :inserted_by_id,
      :updated_by_id,
      :role,
      :status,
      :locale
    ])
    |> validate_email(opts)
    |> validate_confirmation(:password, message: dgettext("errors", "does not match password"))
    |> validate_password(opts)
    |> validate_name(:first_name)
    |> validate_name(:last_name)
  end

  @doc """
  A changeset for updating a user's profile (name, phone, address, etc.).
  """
  def profile_changeset(user, attrs, current_user_id \\ nil) do
    user
    |> cast(attrs, [
      :first_name,
      :last_name
    ])
    |> validate_name(:first_name)
    |> validate_name(:last_name)
    |> maybe_put_change(:updated_by_id, current_user_id)
  end

  defp maybe_put_change(changeset, _field, nil), do: changeset
  defp maybe_put_change(changeset, field, user_id), do: put_change(changeset, field, user_id)

  @doc """
  A user changeset for changing the email.

  It requires the email to change otherwise an error is added.
  """
  def email_changeset(user, attrs, opts \\ []) do
    user
    |> cast(attrs, [:email])
    |> validate_email(opts)
    |> case do
      %{changes: %{email: _}} = changeset -> changeset
      %{} = changeset -> add_error(changeset, :email, dgettext("errors", "did not change"))
    end
  end

  @doc """
  A user changeset for changing the password.

  ## Options

    * `:hash_password` - Hashes the password so it can be stored securely
      in the database and ensures the password field is cleared to prevent
      leaks in the logs. If password hashing is not needed and clearing the
      password field is not desired (like when using this changeset for
      validations on a LiveView form), this option can be set to `false`.
      Defaults to `true`.
  """
  def password_changeset(user, attrs, opts \\ []) do
    user
    |> cast(attrs, [:password])
    |> validate_confirmation(:password, message: dgettext("errors", "does not match password"))
    |> validate_password(opts)
  end

  @doc """
  Confirms the account by setting `confirmed_at`.
  """
  def confirm_changeset(user) do
    now = DateTime.utc_now() |> DateTime.truncate(:second)
    change(user, confirmed_at: now)
  end

  @doc """
  Verifies the password.

  If there is no user or the user doesn't have a password, we call
  `Bcrypt.no_user_verify/0` to avoid timing attacks.
  """
  def valid_password?(%HospitalManager.Accounts.User{hashed_password: hashed_password}, password)
      when is_binary(hashed_password) and byte_size(password) > 0 do
    Bcrypt.verify_pass(password, hashed_password)
  end

  def valid_password?(_, _) do
    Bcrypt.no_user_verify()
    false
  end

  @doc """
  Validates the current password otherwise adds an error to the changeset.
  """
  def validate_current_password(changeset, password) do
    changeset = cast(changeset, %{current_password: password}, [:current_password])

    if valid_password?(changeset.data, password) do
      changeset
    else
      add_error(changeset, :current_password, dgettext("errors", "is not valid"))
    end
  end
end
