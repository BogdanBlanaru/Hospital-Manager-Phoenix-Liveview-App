defmodule HospitalManager.Departments do
  @moduledoc """
  Context module for managing hospital departments, including CRUD and filtering logic.
  """
  import Ecto.Query, warn: false
  alias HospitalManager.Repo

  alias HospitalManager.Departments.Department

  import HospitalManager.Utils.QueryHelpers

  def list_departments_paginated(params \\ %{}) do
    page_num = Map.get(params, "page", 1)
    page_size = Map.get(params, "page_size", 15)
    search_name = Map.get(params, "search_name", "")
    search_inserted_by = Map.get(params, "search_inserted_by", "")
    search_updated_by = Map.get(params, "search_updated_by", "")
    sort_by = Map.get(params, "sort_by", "name")
    sort_direction = Map.get(params, "sort_direction", "asc")

    allowed_sort_fields = [:name, :inserted_by_id, :updated_by_id, :inserted_at, :updated_at]
    sort_by_atom = get_sort_by(sort_by, allowed_sort_fields, :name)
    sort_dir_atom = get_sort_direction(sort_direction)

    query =
      from d in Department,
        order_by: [{^sort_dir_atom, field(d, ^sort_by_atom)}],
        preload: [:inserted_by, :updated_by]

    query =
      query
      |> maybe_filter(:name, search_name)
      |> maybe_filter(:inserted_by_id, search_inserted_by)
      |> maybe_filter(:updated_by_id, search_updated_by)

    Repo.paginate(query, page: page_num, page_size: page_size)
  end

  def get_department!(id), do: Repo.get!(Department, id)

  def create_department(attrs, current_user) do
    %Department{}
    |> change_department(attrs, current_user)
    |> Repo.insert()
  end

  def update_department(%Department{} = department, attrs, current_user) do
    department
    |> change_department(attrs, current_user)
    |> Repo.update()
  end

  def delete_department(%Department{} = department) do
    Repo.delete(department)
  end

  def change_department(%Department{} = department, attrs, current_user) do
    Department.changeset(department, attrs, current_user)
  end

  def search_departments_for_selection(query) do
    pattern = "%#{query}%"

    HospitalManager.Departments.Department
    |> where([d], ilike(d.name, ^pattern))
    |> order_by(:name)
    |> Repo.all()
  end
end
