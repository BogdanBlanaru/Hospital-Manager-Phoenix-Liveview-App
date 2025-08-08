defmodule HospitalManager.Nomenclatures.Drug do
  @moduledoc """
  Defines the Ecto schema for drugs, including fields, types,
  and changesets for data validation and transformation.
  """
  use Ecto.Schema
  import Ecto.Changeset
  alias HospitalManager.Utils.Auditable

  schema "drugs" do
    field :code, :string
    field :name, :string
    field :active_substance, :string
    field :concentration, :string
    field :pharmaceutical_form, :string
    field :presentation_mode, :string
    field :company, :string
    field :country, :string
    field :atc_code, :string
    field :is_narcotic, :boolean, default: false
    field :is_fractional, :boolean, default: false
    field :is_special, :boolean, default: false
    field :is_brand, :boolean, default: false
    field :has_bio_equiv, :boolean, default: false
    field :qty_per_package, :integer
    field :price_per_package, :decimal
    field :wholesale_price_per_package, :decimal
    field :prescription_mode, :string
    field :valid_from, :date

    field :last_imported_at, :utc_datetime_usec
    use HospitalManager.Utils.Auditable, user_module: HospitalManager.Accounts.User

    timestamps(updated_at: false, type: :utc_datetime_usec)
  end

  @all_fields [
    :code,
    :name,
    :active_substance,
    :concentration,
    :pharmaceutical_form,
    :presentation_mode,
    :company,
    :country,
    :atc_code,
    :is_narcotic,
    :is_fractional,
    :is_special,
    :is_brand,
    :has_bio_equiv,
    :qty_per_package,
    :price_per_package,
    :wholesale_price_per_package,
    :prescription_mode,
    :valid_from
  ]

  @required_fields [
    :code,
    :name,
    :active_substance,
    :pharmaceutical_form,
    :atc_code,
    :valid_from
  ]

  @doc false
  def changeset(drug \\ %__MODULE__{}, attrs, current_user \\ nil) do
    drug
    |> cast(attrs, @all_fields)
    |> validate_required(@required_fields)
    |> unique_constraint(:code)
    |> cast_string_boolean(attrs, :is_narcotic)
    |> cast_string_boolean(attrs, :is_fractional)
    |> cast_string_boolean(attrs, :is_special)
    |> cast_string_boolean(attrs, :is_brand)
    |> cast_string_boolean(attrs, :has_bio_equiv)
    |> cast_qty_from_string(attrs)
    |> Auditable.maybe_put_audit_fields(current_user)
  end

  defp cast_string_boolean(changeset, data, field, opts \\ []) do
    true_values = Keyword.get(opts, :true_values, ["true", "1"])
    false_values = Keyword.get(opts, :false_values, ["false", "0"])
    val = Map.get(data, Atom.to_string(field), Map.get(data, field))

    cond do
      val in true_values -> Ecto.Changeset.put_change(changeset, field, true)
      val in false_values -> Ecto.Changeset.put_change(changeset, field, false)
      is_boolean(val) -> Ecto.Changeset.put_change(changeset, field, val)
      true -> changeset
    end
  end

  defp cast_qty_from_string(changeset, attrs) do
    field = :qty_per_package
    val = Map.get(attrs, Atom.to_string(field), Map.get(attrs, field))
    do_cast_integer(changeset, field, val)
  end

  defp do_cast_integer(changeset, field, val) when is_integer(val) do
    put_change(changeset, field, val)
  end

  defp do_cast_integer(changeset, field, val) when val in [nil, ""] do
    put_change(changeset, field, nil)
  end

  defp do_cast_integer(changeset, field, val) do
    case Integer.parse(to_string(val)) do
      {int_val, ""} -> put_change(changeset, field, int_val)
      _ -> add_error(changeset, field, "is not a valid integer")
    end
  end
end
