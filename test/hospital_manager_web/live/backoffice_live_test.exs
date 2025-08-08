defmodule HospitalManagerWeb.Live.BackofficeLive.IndexTest do
  use HospitalManagerWeb.ConnCase, async: false

  import Phoenix.LiveViewTest
  import HospitalManager.AccountsFixtures

  alias HospitalManager.Backoffice

  defp admin_user_fixture(attrs \\ %{}) do
    user_attrs = Map.merge(%{role: "admin"}, attrs)
    user_fixture(user_attrs)
  end

  defp mock_dashboard_stats do
    %{
      contract_count: 150,
      drug_count: 150,
      doctor_count: 40,
      diagnosis_count: 60,
      speciality_count: 25,
      sequence_count: 10,
      inventory_item_count: 300,
      patient_count: 50,
      contract_type_count: 5,
      employed_doctor_count: 35,
      hospitalisation_count: 20,
      supplier_count: 10,
      contract_laboratory_service_count: 10,
      laboratory_service_count: 10,
      department_count: 10,
      drug_details: %{
        narcotic: 15,
        special: 30,
        brand: 75,
        fractional: 30
      },
      employed_doctor_details: %{
        by_speciality: [
          {"Cardiology", 8},
          {"Neurology", 6},
          {"Pediatrics", 7},
          {"Emergency Medicine", 5},
          {"Internal Medicine", 9}
        ]
      },
      inventory_details: %{
        by_store: [
          {"Main Pharmacy", 120},
          {"Emergency Ward", 80},
          {"ICU", 50},
          {"Pediatrics", 50}
        ],
        expiring_soon_count: 12
      },
      patient_details: %{
        by_gender: %{"M" => 30, "F" => 20},
        by_insurance_house: [{"CAS Brașov", 10}, {"CAS București", 15}]
      },
      contract_type_details: %{
        by_patient_count: [{"CASH", 25}, {"CAS", 20}, {"Private", 5}]
      },
      hospitalisation_details: %{
        continuous_count: 15
      }
    }
  end

  setup do
    user = admin_user_fixture()
    conn = log_in_user(build_conn(), user)
    :ok = :meck.new(Backoffice, [:passthrough])
    teardown = fn -> :meck.unload(Backoffice) end
    {:ok, conn: conn, teardown: teardown}
  end

  describe "Index Mounting and Rendering" do
    test "mounts and displays backoffice dashboard", %{conn: conn, teardown: teardown} do
      :meck.expect(Backoffice, :get_dashboard_stats, 0, &mock_dashboard_stats/0)
      {:ok, _view, html} = live(conn, ~p"/backoffice")

      assert html =~ "Backoffice Portal"
      assert html =~ "Nomenclatures"
      # Add assertion for the new card's title
      assert html =~ "Contract Types"
      # Check that the new count is displayed
      assert html =~ "<p class=\"text-5xl font-bold text-gray-800\">5</p>"
      assert html =~ "Inventories"

      assert html =~ "150"
      assert html =~ "25"
      assert html =~ "300"
      assert html =~ "50"
      assert html =~ "20"

      assert html =~ "Patients"
      assert html =~ "Hospitalisations"
      assert html =~ "Drugs Nomenclature"
      assert html =~ "Specialities Nomenclature"
      assert html =~ "Pharmacy Inventory"

      assert html =~ "Manage patient records and demographics."
      assert html =~ "Overview and management of patient admissions."
      assert html =~ "Manage the catalog of medical drugs"
      assert html =~ "Administer medical specialities"
      assert html =~ "Oversee the pharmacy stock levels"

      assert :meck.validate(Backoffice)
    after
      teardown.()
    end

    test "displays correct navigation links", %{conn: conn, teardown: teardown} do
      :meck.expect(Backoffice, :get_dashboard_stats, 0, &mock_dashboard_stats/0)
      {:ok, view, _html} = live(conn, ~p"/backoffice")

      assert has_element?(view, "a[href='/backoffice/patients']")
      # Add assertion for the new card's link
      assert has_element?(view, "a[href='/backoffice/contract-types']")
      assert has_element?(view, "a[href='/backoffice/hospitalisations']")
      assert has_element?(view, "a[href='/backoffice/nomenclature/drugs']")
      assert has_element?(view, "a[href='/backoffice/nomenclature/specialities']")
      assert has_element?(view, "a[href='/backoffice/pharmacy/inventory']")

      assert :meck.validate(Backoffice)
    after
      teardown.()
    end
  end

  describe "Toggle Details Functionality" do
    test "toggles specialities section details", %{conn: conn, teardown: teardown} do
      stats = mock_dashboard_stats()

      :meck.expect(Backoffice, :get_dashboard_stats, 0, fn ->
        stats
      end)

      {:ok, view, html} = live(conn, ~p"/backoffice")

      refute html =~ "No detailed chart available for this section"

      view
      |> element("button[phx-value-for='specialities']")
      |> render_click()

      updated_html = render(view)
      assert updated_html =~ "No detailed chart available for this section"

      view
      |> element("button[phx-value-for='specialities']")
      |> render_click()

      final_html = render(view)
      refute final_html =~ "No detailed chart available for this section"

      assert :meck.validate(Backoffice)
    after
      teardown.()
    end

    test "toggles hospitalisations section details", %{conn: conn, teardown: teardown} do
      stats = mock_dashboard_stats()

      :meck.expect(Backoffice, :get_dashboard_stats, 0, fn ->
        stats
      end)

      {:ok, view, html} = live(conn, ~p"/backoffice")

      # Initially, details should be hidden
      refute html =~ "Active Hospitalisations"
      refute html =~ "Continuous Type"

      # Click toggle for hospitalisations section
      view
      |> element("button[phx-value-for='hospitalisations']")
      |> render_click()

      # Now details should be visible
      updated_html = render(view)
      assert updated_html =~ "Active Hospitalisations"
      assert updated_html =~ "Continuous Type"
      assert updated_html =~ "15"

      # Toggle again to hide
      view
      |> element("button[phx-value-for='hospitalisations']")
      |> render_click()

      # Details should be hidden again
      final_html = render(view)
      refute final_html =~ "Active Hospitalisations"

      assert :meck.validate(Backoffice)
    after
      teardown.()
    end

    test "toggles inventory section details", %{conn: conn, teardown: teardown} do
      stats = mock_dashboard_stats()

      :meck.expect(Backoffice, :get_dashboard_stats, 0, fn ->
        stats
      end)

      {:ok, view, html} = live(conn, ~p"/backoffice")

      refute html =~ "Breakdown by Store"

      view
      |> element("button[phx-value-for='inventory']")
      |> render_click()

      updated_html = render(view)
      assert updated_html =~ "Breakdown by Store"
      assert updated_html =~ "Main Pharmacy"
      assert updated_html =~ "120"
      assert updated_html =~ "Items expiring in next 30 days"
      assert updated_html =~ "12"

      view
      |> element("button[phx-value-for='inventory']")
      |> render_click()

      final_html = render(view)
      refute final_html =~ "Breakdown by Store"

      assert :meck.validate(Backoffice)
    after
      teardown.()
    end

    test "can toggle multiple sections independently", %{conn: conn, teardown: teardown} do
      stats = mock_dashboard_stats()

      :meck.expect(Backoffice, :get_dashboard_stats, 0, fn ->
        stats
      end)

      {:ok, view, _html} = live(conn, ~p"/backoffice")

      view |> element("button[phx-value-for='drugs']") |> render_click()
      view |> element("button[phx-value-for='inventory']") |> render_click()

      updated_html = render(view)
      assert updated_html =~ "Breakdown by Type"
      assert updated_html =~ "Breakdown by Store"
      assert updated_html =~ "Narcotic"
      assert updated_html =~ "Main Pharmacy"

      view |> element("button[phx-value-for='drugs']") |> render_click()

      final_html = render(view)
      refute final_html =~ "Breakdown by Type"
      assert final_html =~ "Breakdown by Store"

      assert :meck.validate(Backoffice)
    after
      teardown.()
    end
  end

  describe "Stats Display" do
    test "handles zero stats gracefully", %{conn: conn, teardown: teardown} do
      empty_stats = %{
        contract_count: 0,
        drug_count: 0,
        doctor_count: 0,
        diagnosis_count: 0,
        speciality_count: 0,
        sequence_count: 0,
        employed_doctor_count: 0,
        inventory_item_count: 0,
        patient_count: 0,
        contract_type_count: 0,
        laboratory_service_count: 0,
        hospitalisation_count: 0,
        supplier_count: 0,
        contract_laboratory_service_count: 0,
        department_count: 0,
        drug_details: %{narcotic: 0, special: 0, brand: 0, fractional: 0},
        inventory_details: %{by_store: [], expiring_soon_count: 0},
        patient_details: %{by_gender: %{}, by_insurance_house: []},
        contract_type_details: %{by_patient_count: []},
        employed_doctor_details: %{by_speciality: []},
        hospitalisation_details: %{continuous_count: 0},
        diagnosis_details: %{by_entity_level: []}
      }

      :meck.expect(Backoffice, :get_dashboard_stats, 0, fn ->
        empty_stats
      end)

      {:ok, view, html} = live(conn, ~p"/backoffice")

      assert html =~ ~r|>0<|

      view
      |> element("button[phx-value-for='contract_types']")
      |> render_click()

      updated_html = render(view)
      assert updated_html =~ "No detailed chart available for this section"

      refute updated_html =~ "width: 10%"
      refute updated_html =~ "width: 20%"
      refute updated_html =~ "width: 50%"

      assert :meck.validate(Backoffice)
    after
      teardown.()
    end
  end
end
