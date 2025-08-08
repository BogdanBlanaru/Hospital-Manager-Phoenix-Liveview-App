defmodule HospitalManager.LabTests.LabTest do
  @moduledoc "Schema for a lab test (Cerere de laborator)."
  use Ecto.Schema
  import Ecto.Changeset

  alias HospitalManager.Accounts.User
  alias HospitalManager.Doctors.Doctor
  alias HospitalManager.Hospitalisations.Hospitalisation
  alias HospitalManager.LabTests.LabTestItem
  alias HospitalManager.Sequences
  alias HospitalManager.Utils.Auditable

  # Constants
  @statuses ["Creata", "Cu rezultat", "Anulata"]
  @contracts ["IDS", "Privat", "CNAS"]
  @default_starting_number 50_000
  @fallback_number 50_001

  def statuses, do: @statuses
  def contracts, do: @contracts

  schema "lab_tests" do
    field :number, :string
    field :status, :string, default: "Creata"
    field :contract, :string, default: "IDS"
    field :packet_name, :string
    field :total_price, :decimal, default: Decimal.new(0)

    belongs_to :hospitalisation, Hospitalisation
    belongs_to :doctor, Doctor
    has_many :items, LabTestItem, preload_order: [asc: :id]

    use Auditable, user_module: User

    timestamps(type: :utc_datetime_usec)
  end

  @doc false
  def changeset(test, attrs, current_user) do
    test
    |> cast(attrs, [
      :status,
      :contract,
      :packet_name,
      :hospitalisation_id,
      :doctor_id,
      :total_price
    ])
    |> validate_required([:status, :contract, :hospitalisation_id, :doctor_id])
    |> validate_inclusion(:status, statuses())
    |> validate_inclusion(:contract, contracts())
    |> generate_number()
    |> Auditable.maybe_put_audit_fields(current_user)
  end

  defp generate_number(changeset) do
    case get_field(changeset, :number) do
      nil -> assign_next_number(changeset)
      _ -> changeset
    end
  end

  defp assign_next_number(changeset) do
    case Sequences.get_next_number("lab_test") do
      {:ok, number} ->
        put_change(changeset, :number, number)

      {:error, :sequence_not_found} ->
        get_next_fallback_number(changeset)
    end
  end

  defp get_next_fallback_number(changeset) do
    import Ecto.Query

    last_number =
      HospitalManager.Repo.one(
        from(t in __MODULE__,
          select: max(t.number),
          where: not is_nil(t.number)
        )
      ) || "#{@default_starting_number}"

    next_number = parse_and_increment_number(last_number)
    put_change(changeset, :number, "#{next_number}")
  end

  defp parse_and_increment_number(last_number) do
    case Integer.parse(last_number) do
      {num, ""} -> num + 1
      _ -> @fallback_number
    end
  end
end
