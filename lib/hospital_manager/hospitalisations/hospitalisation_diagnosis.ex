defmodule HospitalManager.Hospitalisations.HospitalisationDiagnosis do
  @moduledoc """
  Schema for diagnoses associated with a hospitalisation.
  Supports both primary and secondary diagnoses with different layouts
  for day vs continuous hospitalisation types.
  """
  use Ecto.Schema
  import Ecto.Changeset

  alias HospitalManager.Accounts.User
  alias HospitalManager.Hospitalisations.Hospitalisation
  alias HospitalManager.Nomenclatures.Diagnosis
  alias HospitalManager.Utils.Auditable

  @diagnosis_types [
    "internal",
    "principal",
    "principal_2",
    "discharge",
    "72_hour",
    "secondary"
  ]

  def diagnosis_types, do: @diagnosis_types

  schema "hospitalisation_diagnoses" do
    field :diagnosis_type, :string
    field :custom_code, :string
    field :custom_name, :string
    field :notes, :string

    belongs_to :hospitalisation, Hospitalisation
    belongs_to :diagnosis, Diagnosis, foreign_key: :diagnosis_id, type: :id

    use Auditable, user_module: User

    timestamps(type: :utc_datetime)
  end

  @doc false
  def changeset(hospitalisation_diagnosis, attrs, current_user \\ nil) do
    hospitalisation_diagnosis
    |> cast(attrs, [
      :diagnosis_type,
      :custom_code,
      :custom_name,
      :notes,
      :hospitalisation_id,
      :diagnosis_id
    ])
    |> validate_required([:diagnosis_type, :hospitalisation_id])
    |> validate_inclusion(:diagnosis_type, @diagnosis_types)
    |> validate_diagnosis_or_custom()
    |> unique_constraint([:hospitalisation_id, :diagnosis_type, :diagnosis_id],
      name: :unique_hospitalisation_diagnosis_type
    )
    |> foreign_key_constraint(:hospitalisation_id)
    |> foreign_key_constraint(:diagnosis_id)
    |> Auditable.maybe_put_audit_fields(current_user)
  end

  defp validate_diagnosis_or_custom(changeset) do
    diagnosis_id = get_field(changeset, :diagnosis_id)
    custom_code = get_field(changeset, :custom_code)
    custom_name = get_field(changeset, :custom_name)

    cond do
      diagnosis_id ->
        changeset

      custom_code && custom_name ->
        changeset

      true ->
        changeset
        |> add_error(:diagnosis_id, "Either select a diagnosis or provide custom code and name")
        |> add_error(:custom_code, "Required when not selecting an existing diagnosis")
        |> add_error(:custom_name, "Required when not selecting an existing diagnosis")
    end
  end
end
