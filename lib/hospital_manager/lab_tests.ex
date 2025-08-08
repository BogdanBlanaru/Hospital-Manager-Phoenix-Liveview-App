defmodule HospitalManager.LabTests do
  @moduledoc "The context for Lab Tests (Cereri de laborator)."
  import Ecto.Query, warn: false

  alias HospitalManager.LabTests.LabTest
  alias HospitalManager.LabTests.LabTestItem
  alias HospitalManager.Repo
  alias HospitalManager.Utils.QueryHelpers

  @page_size 15

  def list_lab_tests_for_hospitalisation(hospitalisation_id) do
    from(test in LabTest,
      where: test.hospitalisation_id == ^hospitalisation_id,
      preload: [:doctor, doctor: [:medical_doctor]],
      order_by: [desc: :inserted_at, desc: :id]
    )
    |> Repo.all()
  end

  def get_lab_test!(id) do
    query =
      from(test in LabTest,
        where: test.id == ^id,
        select:
          struct(test, [
            :id,
            :number,
            :status,
            :contract,
            :packet_name,
            :total_price,
            :inserted_at,
            :updated_at,
            :hospitalisation_id,
            :doctor_id
          ])
      )

    items_preload_query =
      from(i in LabTestItem,
        select:
          struct(i, [
            :id,
            :price,
            :result,
            :reference_values,
            :notes,
            :lab_test_id,
            :laboratory_service_id,
            :inserted_at,
            :updated_at
          ]),
        preload: [laboratory_service: [:inserted_by, :updated_by]]
      )

    Repo.one!(query)
    |> Repo.preload(
      hospitalisation: [:patient, patient: :user],
      doctor: [:medical_doctor],
      items: items_preload_query
    )
  end

  def get_lab_test_item!(id) do
    query =
      from(item in LabTestItem,
        where: item.id == ^id,
        select:
          struct(item, [
            :id,
            :price,
            :result,
            :reference_values,
            :notes,
            :lab_test_id,
            :laboratory_service_id,
            :inserted_at,
            :updated_at
          ])
      )

    Repo.one!(query)
    |> Repo.preload(:laboratory_service)
  end

  @doc """
  Creates a new lab test.
  """
  def create_lab_test(attrs, hospitalisation, current_user) do
    full_attrs =
      Map.merge(attrs, %{
        "hospitalisation_id" => hospitalisation.id,
        "doctor_id" => hospitalisation.doctor_id
      })

    %LabTest{}
    |> LabTest.changeset(full_attrs, current_user)
    |> Repo.insert()
  end

  @doc """
  Updates a lab test.
  """
  def update_lab_test(%LabTest{} = test, attrs, current_user) do
    attrs_with_ids =
      attrs
      |> Map.put("hospitalisation_id", test.hospitalisation_id)
      |> Map.put("doctor_id", test.doctor_id)

    test
    |> LabTest.changeset(attrs_with_ids, current_user)
    |> Repo.update()
  end

  def change_lab_test(%LabTest{} = test, attrs, current_user) do
    LabTest.changeset(test, attrs, current_user)
  end

  @doc """
  Deletes a lab test.
  """
  def delete_lab_test(%LabTest{} = test) do
    Repo.delete(test)
  end

  def add_item_to_test(lab_test_id, attrs, current_user) do
    %LabTestItem{lab_test_id: lab_test_id}
    |> LabTestItem.changeset(attrs, current_user)
    |> Repo.insert()
    |> case do
      {:ok, item} ->
        # Update total price
        update_test_total_price(lab_test_id)
        {:ok, item}

      error ->
        error
    end
  end

  def change_lab_test_item(%LabTestItem{} = item, attrs, current_user) do
    LabTestItem.changeset(item, attrs, current_user)
  end

  def update_lab_test_item(%LabTestItem{} = item, attrs, current_user) do
    attrs_with_ids =
      attrs
      |> Map.put("lab_test_id", item.lab_test_id)
      |> Map.put("laboratory_service_id", item.laboratory_service_id)

    item
    |> LabTestItem.changeset(attrs_with_ids, current_user)
    |> Repo.update()
    |> case do
      {:ok, updated_item} ->
        # Update total price
        update_test_total_price(item.lab_test_id)
        {:ok, updated_item}

      error ->
        error
    end
  end

  def delete_lab_test_item(%LabTestItem{} = item) do
    test_id = item.lab_test_id

    Repo.delete(item)
    |> case do
      {:ok, _} ->
        # Update total price
        update_test_total_price(test_id)
        {:ok, item}

      error ->
        error
    end
  end

  defp update_test_total_price(lab_test_id) do
    total =
      from(i in LabTestItem,
        where: i.lab_test_id == ^lab_test_id,
        select: sum(i.price)
      )
      |> Repo.one()
      |> Kernel.||(Decimal.new(0))

    from(t in LabTest, where: t.id == ^lab_test_id)
    |> Repo.update_all(set: [total_price: total])
  end

  @doc """
  Returns a paginated list of lab tests for a given hospitalisation, with sorting and filtering.
  """
  def list_lab_tests(hospitalisation_id, params) do
    sort_by = String.to_atom(params["sort_by"] || "inserted_at")
    sort_direction = QueryHelpers.get_sort_direction(params["sort_direction"])
    page_number = QueryHelpers.get_page_number(params["page"])

    query =
      from(test in LabTest)
      |> where([test], test.hospitalisation_id == ^hospitalisation_id)
      |> apply_filters(params)
      |> order_by([test], {^sort_direction, field(test, ^sort_by)})
      |> select(
        [test],
        struct(test, [:id, :number, :status, :contract, :packet_name, :inserted_at, :doctor_id])
      )

    page = Repo.paginate(query, page: page_number, page_size: @page_size)
    preloaded_entries = Repo.preload(page.entries, doctor: [:medical_doctor])

    %{page | entries: preloaded_entries}
  end

  @doc """
  Returns a paginated list of items for a given lab test, with sorting and filtering.
  """
  def list_test_items(test_id, params) do
    sort_by_str = params["sort_by"] || "code"
    sort_direction = QueryHelpers.get_sort_direction(params["sort_direction"])
    page_number = QueryHelpers.get_page_number(params["page"])

    sort_by_atom = String.to_atom(sort_by_str)

    query =
      from(i in LabTestItem,
        where: i.lab_test_id == ^test_id,
        join: s in assoc(i, :laboratory_service)
      )
      |> apply_item_filters(params)

    query =
      if sort_by_atom in [:price, :result, :reference_values, :notes] do
        order_by(query, [i, _s], {^sort_direction, field(i, ^sort_by_atom)})
      else
        order_by(query, [_i, s], {^sort_direction, field(s, ^sort_by_atom)})
      end

    query =
      select(
        query,
        [i, _s],
        struct(i, [
          :id,
          :price,
          :result,
          :reference_values,
          :notes,
          :lab_test_id,
          :laboratory_service_id,
          :inserted_at,
          :updated_at
        ])
      )

    page = Repo.paginate(query, page: page_number, page_size: @page_size)
    preloaded_entries = Repo.preload(page.entries, :laboratory_service)

    %{page | entries: preloaded_entries}
  end

  defp apply_item_filters(query, params) do
    query
    |> maybe_where(params["search_code"], fn q, search ->
      where(q, [_, s], ilike(s.code, ^"%#{search}%"))
    end)
    |> maybe_where(params["search_name"], fn q, search ->
      where(q, [_, s], ilike(s.name, ^"%#{search}%"))
    end)
  end

  defp apply_filters(query, params) do
    query
    |> maybe_where(params["search_number"], fn q, search ->
      where(q, [test], ilike(test.number, ^"%#{search}%"))
    end)
    |> maybe_where(params["search_status"], fn q, status ->
      where(q, [test], test.status == ^status)
    end)
    |> maybe_where(params["search_contract"], fn q, contract ->
      where(q, [test], test.contract == ^contract)
    end)
  end

  defp maybe_where(query, nil, _), do: query
  defp maybe_where(query, "", _), do: query
  defp maybe_where(query, value, func), do: func.(query, value)
end
