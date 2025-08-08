defmodule HospitalManager.Backoffice do
  @moduledoc """
  The Backoffice context, for fetching dashboard statistics.
  """
  import Ecto.Query, warn: false

  alias HospitalManager.Contracts.Contract
  alias HospitalManager.Contracts.ContractLaboratoryService
  alias HospitalManager.Contracts.ContractType
  alias HospitalManager.Contracts.Supplier
  alias HospitalManager.Departments.Department
  alias HospitalManager.Doctors.Doctor
  alias HospitalManager.Hospitalisations.Hospitalisation
  alias HospitalManager.Nomenclature.MedicalDoctor
  alias HospitalManager.Nomenclature.Speciality
  alias HospitalManager.Nomenclatures.Diagnosis
  alias HospitalManager.Nomenclatures.Drug
  alias HospitalManager.Nomenclatures.LaboratoryService
  alias HospitalManager.Patients.Patient
  alias HospitalManager.Pharmacy.InventoryItem
  alias HospitalManager.Repo
  alias HospitalManager.Sequences.Sequence

  @doc """
  Fetches all aggregate and detailed statistics for the dashboard.
  """

  def get_dashboard_stats do
    patient_count_query = from p in base_patient_query(), select: count(p.id)

    %{
      contract_count: Repo.aggregate(Contract, :count, :id),
      contract_type_count: Repo.aggregate(ContractType, :count, :id),
      drug_count: Repo.aggregate(Drug, :count, :id),
      speciality_count: Repo.aggregate(Speciality, :count, :id),
      doctor_count: Repo.aggregate(MedicalDoctor, :count, :id),
      diagnosis_count: Repo.aggregate(Diagnosis, :count, :id),
      laboratory_service_count: Repo.aggregate(LaboratoryService, :count, :id),
      supplier_count: Repo.aggregate(Supplier, :count, :id),
      contract_laboratory_service_count: Repo.aggregate(ContractLaboratoryService, :count, :id),
      employed_doctor_count:
        Repo.one(from d in Doctor, where: is_nil(d.deleted_at), select: count(d.id)) || 0,
      inventory_item_count: Repo.aggregate(InventoryItem, :count, :id),
      patient_count: Repo.one(patient_count_query) || 0,
      hospitalisation_count: Repo.aggregate(Hospitalisation, :count, :id),
      sequence_count:
        Repo.one(from s in Sequence, where: is_nil(s.deleted_at), select: count(s.id)) || 0,
      department_count: Repo.aggregate(Department, :count, :id),
      drug_details: get_drug_details(),
      inventory_details: get_inventory_details(),
      employed_doctor_details: get_employed_doctor_details(),
      patient_details: get_patient_details(),
      diagnosis_details: get_diagnosis_details(),
      hospitalisation_details: get_hospitalisation_details(),
      laboratory_service_details: get_laboratory_service_details(),
      supplier_details: get_supplier_details(),
      sequence_details: get_sequence_details(),
      contract_details: get_contract_details(),
      contract_laboratory_service_details: get_contract_laboratory_service_details(),
      department_details: get_departments()
    }
  end

  defp base_patient_query do
    from p in Patient,
      join: u in assoc(p, :user),
      where: u.status != "deleted" and u.role == "patient"
  end

  defp get_drug_details do
    query =
      from d in Drug,
        select: %{
          narcotic: sum(fragment("case when ? then 1 else 0 end", d.is_narcotic)),
          special: sum(fragment("case when ? then 1 else 0 end", d.is_special)),
          brand: sum(fragment("case when ? then 1 else 0 end", d.is_brand)),
          fractional: sum(fragment("case when ? then 1 else 0 end", d.is_fractional))
        }

    stats = Repo.one(query) || %{}

    %{
      narcotic: Map.get(stats, :narcotic, 0) || 0,
      special: Map.get(stats, :special, 0) || 0,
      brand: Map.get(stats, :brand, 0) || 0,
      fractional: Map.get(stats, :fractional, 0) || 0
    }
  end

  defp get_inventory_details do
    by_store_query =
      from i in InventoryItem,
        group_by: i.store,
        select: {i.store, count(i.id)}

    today = Date.utc_today()
    in_30_days = Date.add(today, 30)

    expiring_soon_query =
      from i in InventoryItem,
        where: i.expiration_date > ^today and i.expiration_date <= ^in_30_days,
        select: count(i.id)

    %{
      by_store: Repo.all(by_store_query),
      expiring_soon_count: Repo.one(expiring_soon_query) || 0
    }
  end

  defp get_patient_details do
    by_gender_query =
      from [p, _u] in base_patient_query(),
        group_by: p.gender,
        select: {p.gender, count(p.id)}

    by_insurance_house_query =
      from [p, _u] in base_patient_query(),
        join: ih in assoc(p, :insurance_house),
        group_by: ih.name,
        order_by: [desc: count(p.id)],
        limit: 5,
        select: {ih.name, count(p.id)}

    %{
      by_gender: Repo.all(by_gender_query) |> Map.new(),
      by_insurance_house: Repo.all(by_insurance_house_query)
    }
  end

  defp get_employed_doctor_details do
    by_speciality_query =
      from d in Doctor,
        join: s in assoc(d, :speciality),
        where: is_nil(d.deleted_at),
        group_by: s.name,
        select: {s.name, count(d.id)}

    %{
      by_speciality: Repo.all(by_speciality_query)
    }
  end

  defp get_diagnosis_details do
    by_entity_level_query =
      from d in Diagnosis,
        group_by: d.entity_level,
        select: {d.entity_level, count(d.id)}

    %{
      by_entity_level: Repo.all(by_entity_level_query)
    }
  end

  defp get_hospitalisation_details do
    continuous_query =
      from h in Hospitalisation,
        where: h.type == :continuous,
        select: count(h.id)

    %{
      continuous_count: Repo.one(continuous_query) || 0
    }
  end

  defp get_supplier_details do
    start_date = Date.utc_today() |> Date.add(-30)

    {:ok, start_dt} = NaiveDateTime.new(start_date, ~T[00:00:00])

    recently_added_query =
      from s in Supplier,
        where: s.inserted_at >= ^start_dt and s.is_deleted == false,
        select: count(s.id)

    most_recent_list_query =
      from s in Supplier,
        where: s.is_deleted == false,
        order_by: [desc: s.inserted_at],
        limit: 5,
        select: {s.name, s.tin}

    %{
      recently_added_count: Repo.one(recently_added_query) || 0,
      most_recent_list: Repo.all(most_recent_list_query)
    }
  end

  defp get_contract_details do
    today = Date.utc_today()
    in_30_days = Date.add(today, 30)

    active_query =
      from c in Contract,
        where: c.start_date <= ^today and c.end_date >= ^today and c.is_deleted == false,
        select: count(c.id)

    expiring_query =
      from c in Contract,
        where: c.end_date > ^today and c.end_date <= ^in_30_days and c.is_deleted == false,
        select: count(c.id)

    most_recent_list_query =
      from c in Contract,
        join: s in assoc(c, :supplier),
        where: c.is_deleted == false,
        order_by: [desc: c.inserted_at],
        limit: 5,
        select: {c.number, s.name}

    %{
      active_count: Repo.one(active_query) || 0,
      expiring_soon_count: Repo.one(expiring_query) || 0,
      most_recent_list: Repo.all(most_recent_list_query)
    }
  end

  defp get_laboratory_service_details do
    query =
      from ls in LaboratoryService,
        select: %{
          high_level: sum(fragment("case when ? then 1 else 0 end", ls.is_high_level)),
          rec_by_pc: sum(fragment("case when ? then 1 else 0 end", ls.is_rec_by_pc)),
          has_formula: sum(fragment("case when ? then 1 else 0 end", ls.has_formula)),
          in_clinic: sum(fragment("case when ? then 1 else 0 end", ls.is_in_clinic))
        }

    stats = Repo.one(query) || %{}

    %{
      high_level: Map.get(stats, :high_level, 0) || 0,
      rec_by_pc: Map.get(stats, :rec_by_pc, 0) || 0,
      has_formula: Map.get(stats, :has_formula, 0) || 0,
      in_clinic: Map.get(stats, :in_clinic, 0) || 0
    }
  end

  defp get_sequence_details do
    by_doc_type_query =
      from s in Sequence,
        where: is_nil(s.deleted_at),
        group_by: s.doc_type,
        select: {s.doc_type, count(s.id)}

    active_count_query =
      from s in Sequence,
        where: is_nil(s.deleted_at) and not is_nil(s.current_value),
        select: count(s.id)

    %{
      by_doc_type: Repo.all(by_doc_type_query),
      active_sequences: Repo.one(active_count_query) || 0
    }
  end

  defp get_contract_laboratory_service_details do
    details_query =
      from(cls in ContractLaboratoryService,
        where: cls.is_deleted == false,
        select: %{
          avg_price: avg(cls.price),
          min_price: min(cls.price),
          max_price: max(cls.price)
        }
      )

    stats = Repo.one(details_query) || %{}

    %{
      avg_price: stats[:avg_price] || Decimal.new(0),
      min_price: stats[:min_price] || Decimal.new(0),
      max_price: stats[:max_price] || Decimal.new(0)
    }
  end

  defp get_departments(params \\ %{}) do
    HospitalManager.Departments.list_departments_paginated(params)
  end
end
