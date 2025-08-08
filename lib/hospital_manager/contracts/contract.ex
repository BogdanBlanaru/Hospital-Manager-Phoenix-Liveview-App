defmodule HospitalManager.Contracts.Contract do
  @moduledoc """
  Contract schema with overlap validation
  """
  use Ecto.Schema
  use Gettext, backend: HospitalManagerWeb.Gettext
  import Ecto.Changeset
  import Ecto.Query, only: [from: 2]
  alias HospitalManager.Repo
  alias HospitalManager.Utils.Auditable

  alias HospitalManager.Contracts.{ContractType, Supplier}

  schema "contracts" do
    field :number, :string
    field :start_date, :date
    field :end_date, :date
    field :is_default, :boolean, default: false
    field :is_deleted, :boolean, default: false

    belongs_to :contract_type, ContractType, foreign_key: :contract_type_id
    belongs_to :supplier, Supplier, foreign_key: :supplier_id

    use HospitalManager.Utils.Auditable, user_module: HospitalManager.Accounts.User

    timestamps(type: :utc_datetime)
  end

  @doc false
  def changeset(contract, attrs, current_user \\ nil) do
    contract
    |> cast(attrs, [
      :number,
      :start_date,
      :end_date,
      :is_default,
      :is_deleted,
      :contract_type_id,
      :supplier_id
    ])
    |> validate_required([
      :number,
      :start_date,
      :end_date,
      :contract_type_id,
      :supplier_id
    ])
    |> unique_constraint(:number)
    |> foreign_key_constraint(:contract_type_id)
    |> foreign_key_constraint(:supplier_id)
    |> validate_no_date_overlap()
    |> Auditable.maybe_put_audit_fields(current_user)
  end

  defp validate_no_date_overlap(changeset) do
    supplier_id = get_field(changeset, :supplier_id)
    contract_type_id = get_field(changeset, :contract_type_id)
    start_date = get_field(changeset, :start_date)
    end_date = get_field(changeset, :end_date)
    self_id = get_field(changeset, :id)

    if Enum.any?([supplier_id, contract_type_id, start_date, end_date], &is_nil/1) do
      changeset
    else
      base_query =
        from(c in __MODULE__,
          where:
            c.supplier_id == ^supplier_id and
              c.contract_type_id == ^contract_type_id and
              not (c.end_date < ^start_date or c.start_date > ^end_date)
        )

      overlapping_query =
        if self_id do
          from(c in base_query, where: c.id != ^self_id)
        else
          base_query
        end

      if Repo.exists?(overlapping_query) do
        add_error(
          changeset,
          :start_date,
          gettext(
            "The contract period overlaps with an existing contract for the same supplier and type"
          )
        )
      else
        changeset
      end
    end
  end
end
