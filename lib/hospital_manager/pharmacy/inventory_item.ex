defmodule HospitalManager.Pharmacy.InventoryItem do
  @moduledoc """
  Defines the Ecto schema for a pharmacy inventory item.
  """
  use Ecto.Schema
  use Gettext, backend: HospitalManagerWeb.Gettext
  import Ecto.Changeset
  alias HospitalManager.Utils.Auditable

  @required_fields [
    :drug_code,
    :drug_name,
    :quantity,
    :store,
    :unit_of_measure,
    :expiration_date,
    :type
  ]
  @optional_fields [
    :drug_concentration,
    :lot_number,
    :unit_price
  ]
  @all_fields @required_fields ++ @optional_fields

  @stores ["Pharmacy", "Main Warehouse", "Emergency Kit", "-"]
  def stores, do: @stores

  @units_of_measure ["PCS", "VIAL", "BOX", "TABLET", "ML", "MG", "BUC", "FLACON", "-"]
  def units_of_measure, do: @units_of_measure

  @types ["drug", "medical_supplies", "-"]
  def types, do: @types

  schema "pharmacy_items" do
    field :drug_code, :string
    field :drug_name, :string
    field :drug_concentration, :string
    field :quantity, :integer, default: 0
    field :unit_price, :decimal
    field :lot_number, :string
    field :store, :string
    field :unit_of_measure, :string
    field :expiration_date, :date
    field :type, :string, default: "drug"

    use HospitalManager.Utils.Auditable, user_module: HospitalManager.Accounts.User

    timestamps(type: :utc_datetime_usec)
  end

  @doc false
  def changeset(inventory_item \\ %__MODULE__{}, attrs, current_user \\ nil) do
    inventory_item
    |> cast(attrs, @all_fields)
    |> validate_required(@required_fields)
    |> validate_number(:quantity, greater_than_or_equal_to: 0)
    |> validate_number(:unit_price,
      greater_than_or_equal_to: 0,
      message: gettext("must be zero or positive")
    )
    |> validate_inclusion(:store, stores(), message: gettext("Is not a valid store location"))
    |> validate_inclusion(:unit_of_measure, units_of_measure(),
      message: gettext("Is not a valid unit of measure")
    )
    |> validate_inclusion(:type, types(), message: gettext("Is not a valid type"))
    |> validate_not_in_past(:expiration_date)
    |> Auditable.maybe_put_audit_fields(current_user)
  end

  @doc """
  Validates that the given date field is not in the past.
  A date is considered invalid if it is today or any past date.
  """
  def validate_not_in_past(changeset, field, opts \\ []) do
    message = opts[:message] || gettext("Expiration date must be in the future")

    validate_change(changeset, field, fn ^field, date ->
      if date && Date.compare(date, Date.utc_today()) != :gt do
        [{field, message}]
      else
        []
      end
    end)
  end
end
