defmodule HospitalManager.MedicationLogs do
  @moduledoc "The context for Medication Logs (Condici)."
  import Ecto.Query, warn: false
  import HospitalManager.Utils.AuditQueryHelpers

  alias HospitalManager.MedicationLogs.MedicationLog
  alias HospitalManager.MedicationLogs.MedicationLogItem
  alias HospitalManager.Repo
  alias HospitalManager.Utils.QueryHelpers

  @page_size 15

  def list_medication_logs_for_hospitalisation(hospitalisation_id) do
    from(log in MedicationLog,
      where: log.hospitalisation_id == ^hospitalisation_id,
      preload: [:inserted_by, :updated_by, doctor: [:medical_doctor]],
      order_by: [desc: :inserted_at, desc: :id]
    )
    |> Repo.all()
  end

  def get_medication_log!(id) do
    query =
      from(log in MedicationLog,
        where: log.id == ^id,
        select:
          struct(log, [
            :id,
            :number,
            :type,
            :status,
            :inserted_at,
            :updated_at,
            :hospitalisation_id,
            :doctor_id
          ])
      )

    items_preload_query =
      from(i in MedicationLogItem,
        select:
          struct(i, [
            :id,
            :requested_quantity,
            :issued_quantity,
            :notes,
            :medication_log_id,
            :pharmacy_item_id,
            :inserted_at,
            :updated_at
          ]),
        preload: [:inserted_by, :updated_by, pharmacy_item: [:inserted_by, :updated_by]]
      )

    Repo.one!(query)
    |> Repo.preload(
      hospitalisation: [:patient, patient: :user],
      doctor: [:medical_doctor],
      items: items_preload_query,
      inserted_by: [],
      updated_by: []
    )
  end

  def get_log_item!(id) do
    query =
      from(item in MedicationLogItem,
        where: item.id == ^id,
        select:
          struct(item, [
            :id,
            :requested_quantity,
            :issued_quantity,
            :notes,
            :medication_log_id,
            :pharmacy_item_id,
            :inserted_at,
            :updated_at
          ])
      )

    Repo.one!(query)
    |> Repo.preload([:pharmacy_item, :inserted_by, :updated_by])
  end

  @doc """
  Creates a new medication log.
  """
  def create_medication_log(attrs, hospitalisation, current_user) do
    full_attrs =
      Map.merge(attrs, %{
        "hospitalisation_id" => hospitalisation.id,
        "doctor_id" => hospitalisation.doctor_id
      })

    %MedicationLog{}
    |> MedicationLog.changeset(full_attrs, current_user)
    |> Repo.insert()
  end

  @doc """
  Updates a medication log.
  """
  def update_medication_log(%MedicationLog{} = log, attrs, current_user) do
    attrs_with_ids =
      attrs
      |> Map.put("hospitalisation_id", log.hospitalisation_id)
      |> Map.put("doctor_id", log.doctor_id)

    log
    |> MedicationLog.changeset(attrs_with_ids, current_user)
    |> Repo.update()
  end

  def change_medication_log(%MedicationLog{} = log, attrs, current_user) do
    MedicationLog.changeset(log, attrs, current_user)
  end

  def add_item_to_log(medication_log_id, attrs, current_user) do
    %MedicationLogItem{medication_log_id: medication_log_id}
    |> MedicationLogItem.changeset(attrs, current_user)
    |> Repo.insert()
  end

  def change_log_item(%MedicationLogItem{} = item, attrs, current_user) do
    MedicationLogItem.changeset(item, attrs, current_user)
  end

  def update_log_item(%MedicationLogItem{} = item, attrs, current_user) do
    attrs_with_ids =
      attrs
      |> Map.put("medication_log_id", item.medication_log_id)
      |> Map.put("pharmacy_item_id", item.pharmacy_item_id)

    item
    |> MedicationLogItem.changeset(attrs_with_ids, current_user)
    |> Repo.update()
  end

  def delete_log_item(%MedicationLogItem{} = item) do
    Repo.delete(item)
  end

  @doc """
  Returns a paginated list of medication logs for a given hospitalisation, with sorting and filtering.
  """
  def list_medication_logs(hospitalisation_id, params) do
    sort_by = String.to_atom(params["sort_by"] || "inserted_at")
    sort_direction = QueryHelpers.get_sort_direction(params["sort_direction"])
    page_number = QueryHelpers.get_page_number(params["page"])

    query =
      from(log in MedicationLog)
      |> where([log], log.hospitalisation_id == ^hospitalisation_id)
      |> apply_filters(params)
      |> apply_log_sorting(sort_by, sort_direction)
      |> select(
        [log],
        struct(log, [
          :id,
          :number,
          :type,
          :status,
          :inserted_at,
          :doctor_id,
          :inserted_by_id,
          :updated_by_id
        ])
      )

    page = Repo.paginate(query, page: page_number, page_size: @page_size)

    preloaded_entries =
      Repo.preload(page.entries, [:inserted_by, :updated_by, doctor: [:medical_doctor]])

    %{page | entries: preloaded_entries}
  end

  @doc """
  Returns a paginated list of items for a given medication log, with sorting and filtering.
  """
  def list_log_items(log_id, params) do
    sort_by_str = params["sort_by"] || "drug_name"
    sort_direction = QueryHelpers.get_sort_direction(params["sort_direction"])
    page_number = QueryHelpers.get_page_number(params["page"])

    sort_by_atom = String.to_atom(sort_by_str)

    query =
      from(i in MedicationLogItem,
        where: i.medication_log_id == ^log_id,
        join: p in assoc(i, :pharmacy_item)
      )
      |> apply_item_filters(params)
      |> apply_item_sorting(sort_by_atom, sort_direction)
      |> select(
        [i, _p],
        struct(i, [
          :id,
          :requested_quantity,
          :issued_quantity,
          :notes,
          :medication_log_id,
          :pharmacy_item_id,
          :inserted_at,
          :updated_at,
          :inserted_by_id,
          :updated_by_id
        ])
      )

    page = Repo.paginate(query, page: page_number, page_size: @page_size)
    preloaded_entries = Repo.preload(page.entries, [:pharmacy_item, :inserted_by, :updated_by])

    %{page | entries: preloaded_entries}
  end

  defp apply_item_filters(query, params) do
    query
    |> maybe_where(params["search_code"], fn q, search ->
      where(q, [_, p], ilike(p.drug_code, ^"%#{search}%"))
    end)
    |> maybe_where(params["search_name"], fn q, search ->
      where(q, [_, p], ilike(p.drug_name, ^"%#{search}%"))
    end)
    |> maybe_filter_by_item_user(params["search_inserted_by"], :inserted_by)
    |> maybe_filter_by_item_user(params["search_updated_by"], :updated_by)
  end

  defp apply_filters(query, params) do
    query
    |> maybe_where(params["search_number"], fn q, search ->
      where(q, [log], ilike(log.number, ^"%#{search}%"))
    end)
    |> maybe_where(params["search_type"], fn q, type ->
      where(q, [log], log.type == ^type)
    end)
    |> maybe_where(params["search_status"], fn q, status ->
      where(q, [log], log.status == ^status)
    end)
    |> maybe_filter_by_log_user(params["search_inserted_by"], :inserted_by)
    |> maybe_filter_by_log_user(params["search_updated_by"], :updated_by)
  end

  defp apply_log_sorting(query, sort_by, sort_direction) do
    case sort_by do
      :inserted_by ->
        query
        |> maybe_join_log_audit_user(:inserted_by)
        |> order_by(
          [log, inserted_by_user: u],
          [
            {^sort_direction,
             fragment("CONCAT(COALESCE(?, ''), ' ', COALESCE(?, ''))", u.first_name, u.last_name)}
          ]
        )

      :updated_by ->
        query
        |> maybe_join_log_audit_user(:updated_by)
        |> order_by(
          [log, updated_by_user: u],
          [
            {^sort_direction,
             fragment("CONCAT(COALESCE(?, ''), ' ', COALESCE(?, ''))", u.first_name, u.last_name)}
          ]
        )

      field when field in [:number, :type, :status, :inserted_at] ->
        order_by(query, [log], {^sort_direction, field(log, ^field)})

      _ ->
        order_by(query, [log], {^sort_direction, :inserted_at})
    end
  end

  defp apply_item_sorting(query, sort_by, sort_direction) do
    case sort_by do
      :inserted_by ->
        query
        |> maybe_join_item_audit_user(:inserted_by)
        |> order_by(
          [i, _p, inserted_by_user: u],
          [
            {^sort_direction,
             fragment("CONCAT(COALESCE(?, ''), ' ', COALESCE(?, ''))", u.first_name, u.last_name)}
          ]
        )

      :updated_by ->
        query
        |> maybe_join_item_audit_user(:updated_by)
        |> order_by(
          [i, _p, updated_by_user: u],
          [
            {^sort_direction,
             fragment("CONCAT(COALESCE(?, ''), ' ', COALESCE(?, ''))", u.first_name, u.last_name)}
          ]
        )

      field when field in [:requested_quantity, :issued_quantity, :notes] ->
        order_by(query, [i, _p], {^sort_direction, field(i, ^field)})

      _ ->
        order_by(query, [_i, p], {^sort_direction, field(p, ^sort_by)})
    end
  end

  defp maybe_filter_by_log_user(query, term, _assoc_name) when term in [nil, ""], do: query

  defp maybe_filter_by_log_user(query, term, assoc_name) do
    alias_name = get_user_alias(assoc_name)

    query
    |> maybe_join_log_audit_user(assoc_name)
    |> where(
      [log, {^alias_name, u}],
      ilike(
        fragment("CONCAT(COALESCE(?, ''), ' ', COALESCE(?, ''))", u.first_name, u.last_name),
        ^"%#{term}%"
      ) or
        ilike(u.email, ^"%#{term}%")
    )
  end

  defp maybe_filter_by_item_user(query, term, _assoc_name) when term in [nil, ""], do: query

  defp maybe_filter_by_item_user(query, term, assoc_name) do
    alias_name = get_user_alias(assoc_name)

    query
    |> maybe_join_item_audit_user(assoc_name)
    |> where(
      [i, _p, {^alias_name, u}],
      ilike(
        fragment("CONCAT(COALESCE(?, ''), ' ', COALESCE(?, ''))", u.first_name, u.last_name),
        ^"%#{term}%"
      ) or
        ilike(u.email, ^"%#{term}%")
    )
  end

  defp maybe_join_log_audit_user(query, assoc_name) do
    alias_name = get_user_alias(assoc_name)

    if has_named_binding?(query, alias_name) do
      query
    else
      join(query, :left, [log], u in assoc(log, ^assoc_name), as: ^alias_name)
    end
  end

  defp maybe_join_item_audit_user(query, assoc_name) do
    alias_name = get_user_alias(assoc_name)

    if has_named_binding?(query, alias_name) do
      query
    else
      join(query, :left, [i, _p], u in assoc(i, ^assoc_name), as: ^alias_name)
    end
  end

  defp maybe_where(query, nil, _), do: query
  defp maybe_where(query, "", _), do: query
  defp maybe_where(query, value, func), do: func.(query, value)
end
