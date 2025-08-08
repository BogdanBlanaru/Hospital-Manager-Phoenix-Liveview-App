defmodule HospitalManager.Sequences.Sequence do
  @moduledoc """
  The Sequence schema for managing document number generation.

  This schema defines sequences that can be used to generate sequential document numbers
  with customizable prefixes, starting values, and increments. Each document type can have
  exactly one sequence configuration.

  ## Fields

  * `doc_type` - The type of document this sequence is for (required, unique)
  * `prefix` - Optional prefix for generated numbers (default: "")
  * `initial_value` - Starting value for the sequence (default: 1)
  * `increment` - How much to increment by each time (default: 1)
  * `num_length` - Controls padding/length of generated numbers (optional)
  * `current_value` - Tracks the current value in the sequence (optional)

  ## Examples

      # Creating a sequence for invoices
      %Sequence{
        doc_type: "invoice",
        prefix: "INV-",
        initial_value: 1000,
        increment: 1,
        num_length: 6
      }

      # This would generate numbers like: INV-001000, INV-001001, INV-001002, etc.
  """
  use Ecto.Schema
  import Ecto.Changeset

  alias HospitalManager.Utils.Auditable

  schema "sequences" do
    field :doc_type, :string
    field :prefix, :string, default: ""
    field :initial_value, :integer, default: 1
    field :increment, :integer, default: 1
    field :num_length, :integer
    field :current_value, :integer
    field :deleted_at, :utc_datetime

    use HospitalManager.Utils.Auditable, user_module: HospitalManager.Accounts.User

    timestamps(type: :utc_datetime)
  end

  @doc false
  def changeset(sequence, attrs, current_user \\ nil) do
    sequence
    |> cast(attrs, [
      :doc_type,
      :prefix,
      :initial_value,
      :increment,
      :num_length,
      :current_value,
      :deleted_at
    ])
    |> validate_required([:doc_type])
    |> unique_constraint(:doc_type)
    |> validate_number(:initial_value, greater_than: 0)
    |> validate_number(:increment, greater_than: 0)
    |> validate_number(:num_length, greater_than: 0)
    |> Auditable.maybe_put_audit_fields(current_user)
  end
end
