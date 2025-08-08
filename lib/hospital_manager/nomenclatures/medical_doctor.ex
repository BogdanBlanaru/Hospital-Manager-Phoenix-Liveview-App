defmodule HospitalManager.Nomenclature.MedicalDoctor do
  @moduledoc """
  The Doctors schema.
  """
  use Ecto.Schema
  import Ecto.Changeset
  alias HospitalManager.CommonValidators
  alias HospitalManager.Utils.Auditable

  schema "medical_doctors" do
    field :full_name, :string
    field :stencil, :string
    field :valid_from, :date

    use HospitalManager.Utils.Auditable, user_module: HospitalManager.Accounts.User

    timestamps(type: :utc_datetime)
  end

  @doc false
  def changeset(doctor, attrs, current_user \\ nil) do
    doctor
    |> cast(attrs, [:full_name, :stencil, :valid_from])
    |> CommonValidators.validate_name(:full_name)
    |> validate_required([:stencil])
    |> unique_constraint(:stencil)
    |> Auditable.maybe_put_audit_fields(current_user)
  end
end
