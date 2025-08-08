defmodule HospitalManagerWeb.HospitalisationLive.Show do
  @moduledoc """
  A LiveView that displays the detailed information for a single hospitalisation.
  It includes multiple tabs for different sections like overview, patient details,
  medication logs, and diagnoses. It also manages the modals for creating and editing
  logs, items, and diagnoses.
  """
  use HospitalManagerWeb, :live_view
  use Gettext, backend: HospitalManagerWeb.Gettext

  alias HospitalManager.HospitalisationDiagnoses
  alias HospitalManager.Hospitalisations
  alias HospitalManager.Hospitalisations.HospitalisationDiagnosis
  alias HospitalManager.LaboratoryServicesNomenclature
  alias HospitalManager.LabTests
  alias HospitalManager.LabTests.LabTest
  alias HospitalManager.MedicationLogs
  alias HospitalManager.MedicationLogs.MedicationLog
  alias HospitalManager.Pharmacy
  alias HospitalManager.Utils.BreadcrumbHelper
  alias HospitalManager.Utils.LiveViewHelpers
  alias HospitalManager.Utils.SelectOptions
  alias HospitalManagerWeb.HospitalisationLive.Show.DiagnosesTab
  alias HospitalManagerWeb.HospitalisationLive.Show.LabTestsTab
  alias HospitalManagerWeb.HospitalisationLive.Show.MedicationLogsTab

  @impl true
  def mount(params, _session, socket) do
    socket =
      socket
      |> assign(
        active_tab: :overview,
        hospitalisation: nil,
        clinical_notes: [],
        prescribed_drugs: [],
        show_modal: false,
        modal_type: nil,
        modal_title: "",
        changeset: nil,
        pharmacy_items: [],
        search_query: "",
        selected_pharmacy_item_id: nil,
        quantity_to_add: 1,
        selected_log_for_modal: nil,
        selected_log_item_for_modal: nil,
        selected_diagnosis_for_modal: nil,
        show_diagnosis_popup: false,
        diagnosis_search_results: [],
        selected_diagnosis_id: nil,
        diagnosis_input_mode: :existing,
        patch_return_to: "#",
        medication_logs_tab_id: "medication-logs-tab-component",
        diagnoses_tab_id: "diagnoses-tab-component",
        lab_tests_tab_id: "lab-tests-tab-component",
        selected_test_for_modal: nil,
        selected_test_item_for_modal: nil,
        laboratory_services: [],
        services_search_query: "",
        selected_service_id: nil,
        selected_packet: nil
      )
      |> BreadcrumbHelper.assign_breadcrumbs(__MODULE__, :show, params)

    {:ok, socket}
  end

  @impl true
  def handle_params(params, url, socket) do
    socket =
      BreadcrumbHelper.assign_breadcrumbs(
        socket,
        __MODULE__,
        socket.assigns.live_action,
        params
      )

    hospitalisation =
      Hospitalisations.get_hospitalisation_details!(params["id"])
      |> HospitalManager.Repo.preload([:department, :doctor, :patient])

    clinical_notes = generate_mock_clinical_notes(hospitalisation)
    prescribed_drugs = generate_mock_prescribed_drugs(hospitalisation)

    socket =
      socket
      |> assign(
        page_title: gettext("Hospitalisation Details"),
        hospitalisation: hospitalisation,
        active_tab: socket.assigns.active_tab || :overview,
        clinical_notes: clinical_notes,
        prescribed_drugs: prescribed_drugs
      )
      |> assign_patch_return_to(params, url)

    {:noreply, socket}
  end

  @impl true
  def handle_event("change_tab", %{"tab" => tab_id}, socket) do
    {:noreply, assign(socket, :active_tab, String.to_atom(tab_id))}
  end

  # --- Modal Event Handlers ---

  @impl true
  def handle_event("new_log", _, socket) do
    changeset =
      MedicationLogs.change_medication_log(%MedicationLog{}, %{}, socket.assigns.current_user)

    {:noreply,
     assign(socket,
       show_modal: true,
       modal_type: :log_form,
       modal_title: gettext("Create New Medication Log"),
       changeset: changeset
     )}
  end

  @impl true
  def handle_event("new_diagnosis", _, socket) do
    changeset =
      HospitalisationDiagnoses.change_hospitalisation_diagnosis(
        %HospitalisationDiagnosis{},
        %{},
        socket.assigns.current_user
      )

    {:noreply,
     assign(socket,
       show_modal: true,
       modal_type: :diagnosis_form,
       modal_title: gettext("Add New Diagnosis"),
       changeset: changeset,
       selected_diagnosis_for_modal: %HospitalisationDiagnosis{},
       show_diagnosis_popup: false,
       selected_diagnosis_id: nil,
       diagnosis_input_mode: :existing
     )}
  end

  @impl true
  def handle_event("edit_log", %{"id" => encrypted_log_id}, socket) do
    log_id = LiveViewHelpers.decrypt_id!(encrypted_log_id)
    log = MedicationLogs.get_medication_log!(log_id)
    changeset = MedicationLogs.change_medication_log(log, %{}, socket.assigns.current_user)

    {:noreply,
     assign(socket,
       show_modal: true,
       modal_type: :log_form,
       modal_title: gettext("Edit Medication Log"),
       changeset: changeset,
       selected_log_for_modal: log
     )}
  end

  @impl true
  def handle_event("edit_diagnosis", %{"id" => encrypted_diagnosis_id}, socket) do
    diagnosis_id = LiveViewHelpers.decrypt_id!(encrypted_diagnosis_id)
    diagnosis = HospitalisationDiagnoses.get_hospitalisation_diagnosis!(diagnosis_id)

    changeset =
      HospitalisationDiagnoses.change_hospitalisation_diagnosis(
        diagnosis,
        %{},
        socket.assigns.current_user
      )

    diagnosis_mode = if is_nil(diagnosis.diagnosis_id), do: :custom, else: :existing

    {:noreply,
     assign(socket,
       show_modal: true,
       modal_type: :diagnosis_form,
       modal_title: gettext("Edit Diagnosis"),
       changeset: changeset,
       selected_diagnosis_for_modal: diagnosis,
       selected_diagnosis_id: diagnosis.diagnosis_id,
       show_diagnosis_popup: false,
       diagnosis_input_mode: diagnosis_mode
     )}
  end

  @impl true
  def handle_event("edit_log_item", %{"id" => encrypted_item_id}, socket) do
    item_id = LiveViewHelpers.decrypt_id!(encrypted_item_id)
    item = MedicationLogs.get_log_item!(item_id)
    changeset = MedicationLogs.change_log_item(item, %{}, socket.assigns.current_user)

    {:noreply,
     assign(socket,
       show_modal: true,
       modal_type: :edit_log_item,
       modal_title: gettext("Edit Log Item"),
       changeset: changeset,
       selected_log_item_for_modal: item
     )}
  end

  @impl true
  def handle_event("add_drug", %{"log-id" => encrypted_log_id}, socket) do
    log_id = LiveViewHelpers.decrypt_id!(encrypted_log_id)
    pharmacy_items = Pharmacy.list_inventory_items(%{"page_size" => 100}).entries
    selected_log = MedicationLogs.get_medication_log!(log_id)

    {:noreply,
     assign(socket,
       show_modal: true,
       modal_type: :add_drug,
       modal_title: gettext("Add Drug from Pharmacy"),
       pharmacy_items: pharmacy_items,
       search_query: "",
       selected_pharmacy_item_id: nil,
       selected_log_for_modal: selected_log
     )}
  end

  @impl true
  def handle_event("close_modal", _, socket) do
    {:noreply, hide_and_reset_modal(socket)}
  end

  @impl true
  def handle_event("save_log", %{"medication_log" => log_attrs}, socket) do
    current_user = socket.assigns.current_user
    hospitalisation = socket.assigns.hospitalisation
    log_in_modal = socket.assigns.selected_log_for_modal

    result =
      if log_in_modal do
        MedicationLogs.update_medication_log(log_in_modal, log_attrs, current_user)
      else
        MedicationLogs.create_medication_log(log_attrs, hospitalisation, current_user)
      end

    case result do
      {:ok, _saved_log} ->
        message =
          if log_in_modal do
            gettext("Medication log updated successfully.")
          else
            gettext("Medication log created successfully.")
          end

        socket =
          socket
          |> put_flash(:info, message)
          |> hide_and_reset_modal()

        send_update(MedicationLogsTab,
          id: socket.assigns.medication_logs_tab_id,
          command: :refresh
        )

        {:noreply, socket}

      {:error, changeset} ->
        socket = assign(socket, changeset: changeset)
        {:noreply, socket}
    end
  end

  @impl true
  def handle_event("save_diagnosis", %{"hospitalisation_diagnosis" => diagnosis_attrs}, socket) do
    current_user = socket.assigns.current_user
    hospitalisation = socket.assigns.hospitalisation
    diagnosis_in_modal = socket.assigns.selected_diagnosis_for_modal

    enhanced_attrs =
      diagnosis_attrs
      |> Map.put("hospitalisation_id", hospitalisation.id)
      |> maybe_add_diagnosis_id(socket.assigns.selected_diagnosis_id)

    result =
      if diagnosis_in_modal && diagnosis_in_modal.id do
        HospitalisationDiagnoses.update_hospitalisation_diagnosis(
          diagnosis_in_modal,
          enhanced_attrs,
          current_user
        )
      else
        HospitalisationDiagnoses.create_hospitalisation_diagnosis(enhanced_attrs, current_user)
      end

    case result do
      {:ok, _saved_diagnosis} ->
        message =
          if diagnosis_in_modal && diagnosis_in_modal.id do
            gettext("Diagnosis updated successfully.")
          else
            gettext("Diagnosis added successfully.")
          end

        socket =
          socket
          |> put_flash(:info, message)
          |> hide_and_reset_modal()

        send_update(DiagnosesTab,
          id: socket.assigns.diagnoses_tab_id,
          command: :refresh
        )

        {:noreply, socket}

      {:error, changeset} ->
        error_message =
          if Ecto.Changeset.get_change(changeset, :diagnosis_type) do
            gettext("This diagnosis type already exists for this hospitalization.")
          else
            gettext("Failed to save diagnosis. Please check the form for errors.")
          end

        socket
        |> assign(changeset: changeset)
        |> put_flash(:error, error_message)
        |> then(&{:noreply, &1})
    end
  end

  @impl true
  def handle_event("save_log_item", %{"item" => item_attrs}, socket) do
    case MedicationLogs.add_item_to_log(
           socket.assigns.selected_log_for_modal.id,
           item_attrs,
           socket.assigns.current_user
         ) do
      {:ok, _item} ->
        message = gettext("Drug added to log successfully.")

        socket =
          socket
          |> put_flash(:info, message)
          |> hide_and_reset_modal()

        send_update(MedicationLogsTab,
          id: socket.assigns.medication_logs_tab_id,
          command: :refresh
        )

        {:noreply, socket}

      {:error, _changeset} ->
        socket = put_flash(socket, :error, gettext("Could not add drug."))
        {:noreply, socket}
    end
  end

  @impl true
  def handle_event("update_log_item", %{"medication_log_item" => item_attrs}, socket) do
    item = socket.assigns.selected_log_item_for_modal
    current_user = socket.assigns.current_user

    case MedicationLogs.update_log_item(item, item_attrs, current_user) do
      {:ok, _updated_item} ->
        message = gettext("Log item updated successfully.")

        socket =
          socket
          |> put_flash(:info, message)
          |> hide_and_reset_modal()

        send_update(MedicationLogsTab,
          id: socket.assigns.medication_logs_tab_id,
          command: :refresh
        )

        {:noreply, socket}

      {:error, changeset} ->
        socket = assign(socket, changeset: changeset)
        {:noreply, socket}
    end
  end

  @impl true
  def handle_event("search_pharmacy", %{"search" => %{"query" => query}}, socket) do
    items =
      if String.trim(query) == "",
        do: [],
        else: Pharmacy.list_inventory_items(%{"search_name" => query, "page_size" => 100}).entries

    {:noreply, assign(socket, pharmacy_items: items, search_query: query)}
  end

  @impl true
  def handle_event("open_diagnosis_popup", _, socket) do
    {:noreply, assign(socket, show_diagnosis_popup: true)}
  end

  @impl true
  def handle_event("close_diagnosis_popup", _, socket) do
    {:noreply, assign(socket, show_diagnosis_popup: false)}
  end

  @impl true
  def handle_event("close_popup", _, socket) do
    {:noreply, assign(socket, show_diagnosis_popup: false)}
  end

  @impl true
  def handle_event(
        "validate_diagnosis",
        %{"hospitalisation_diagnosis" => diagnosis_attrs},
        socket
      ) do
    current_diagnosis = socket.assigns.selected_diagnosis_for_modal || %HospitalisationDiagnosis{}

    enhanced_attrs =
      diagnosis_attrs
      |> maybe_add_diagnosis_id(socket.assigns.selected_diagnosis_id)

    changeset =
      HospitalisationDiagnoses.change_hospitalisation_diagnosis(
        current_diagnosis,
        enhanced_attrs,
        socket.assigns.current_user
      )

    {:noreply, assign(socket, changeset: changeset)}
  end

  @impl true
  def handle_event("toggle_diagnosis_input_mode", %{"mode" => mode}, socket) do
    new_mode = String.to_atom(mode)

    socket =
      case new_mode do
        :existing ->
          assign(socket,
            diagnosis_input_mode: :existing,
            selected_diagnosis_id: nil
          )

        :custom ->
          assign(socket,
            diagnosis_input_mode: :custom,
            selected_diagnosis_id: nil
          )
      end

    {:noreply, socket}
  end

  @impl true
  def handle_event("select_pharmacy_item", %{"id" => id}, socket) do
    {:noreply, assign(socket, selected_pharmacy_item_id: String.to_integer(id))}
  end

  @impl true
  def handle_event("new_test", _, socket) do
    changeset =
      LabTests.change_lab_test(%LabTest{}, %{}, socket.assigns.current_user)

    {:noreply,
     assign(socket,
       show_modal: true,
       modal_type: :test_form,
       modal_title: gettext("Create New Lab Test"),
       changeset: changeset
     )}
  end

  @impl true
  def handle_event("edit_test", %{"id" => encrypted_test_id}, socket) do
    test_id = LiveViewHelpers.decrypt_id!(encrypted_test_id)
    test = LabTests.get_lab_test!(test_id)
    changeset = LabTests.change_lab_test(test, %{}, socket.assigns.current_user)

    {:noreply,
     assign(socket,
       show_modal: true,
       modal_type: :test_form,
       modal_title: gettext("Edit Lab Test"),
       changeset: changeset,
       selected_test_for_modal: test
     )}
  end

  @impl true
  def handle_event("edit_test_item", %{"id" => encrypted_item_id}, socket) do
    item_id = LiveViewHelpers.decrypt_id!(encrypted_item_id)
    item = LabTests.get_lab_test_item!(item_id)
    changeset = LabTests.change_lab_test_item(item, %{}, socket.assigns.current_user)

    {:noreply,
     assign(socket,
       show_modal: true,
       modal_type: :edit_test_item,
       modal_title: gettext("Edit Test Item"),
       changeset: changeset,
       selected_test_item_for_modal: item
     )}
  end

  @impl true
  def handle_event("add_service", %{"test-id" => encrypted_test_id}, socket) do
    test_id = LiveViewHelpers.decrypt_id!(encrypted_test_id)

    laboratory_services =
      LaboratoryServicesNomenclature.list_laboratory_services(%{"page_size" => 100}).entries

    selected_test = LabTests.get_lab_test!(test_id)

    {:noreply,
     assign(socket,
       show_modal: true,
       modal_type: :add_service,
       modal_title: gettext("Add Laboratory Service"),
       laboratory_services: laboratory_services,
       services_search_query: "",
       selected_service_id: nil,
       selected_test_for_modal: selected_test,
       add_type: "individual",
       selected_package: nil
     )}
  end

  @impl true
  def handle_event("select_add_type", %{"type" => type}, socket) do
    {:noreply, assign(socket, add_type: type, selected_package: nil, selected_service_id: nil)}
  end

  @impl true
  def handle_event("select_package", %{"value" => package}, socket) do
    selected_package = if package == "", do: nil, else: package
    {:noreply, assign(socket, selected_package: selected_package)}
  end

  @impl true
  def handle_event("save_package", _, socket) do
    socket =
      socket
      |> put_flash(:info, gettext("Package functionality will be implemented in the future."))
      |> hide_and_reset_modal()

    send_update(LabTestsTab,
      id: socket.assigns.lab_tests_tab_id,
      command: :refresh
    )

    {:noreply, socket}
  end

  @impl true
  def handle_event("save_test", %{"lab_test" => test_attrs}, socket) do
    current_user = socket.assigns.current_user
    hospitalisation = socket.assigns.hospitalisation
    test_in_modal = socket.assigns.selected_test_for_modal

    result =
      if test_in_modal do
        LabTests.update_lab_test(test_in_modal, test_attrs, current_user)
      else
        LabTests.create_lab_test(test_attrs, hospitalisation, current_user)
      end

    case result do
      {:ok, _saved_test} ->
        message =
          if test_in_modal do
            gettext("Lab test updated successfully.")
          else
            gettext("Lab test created successfully.")
          end

        # Get saved state or use defaults
        saved_state =
          Map.get(socket.assigns, :lab_test_saved_state, %{
            query_params: %{},
            view_mode: :list
          })

        socket =
          socket
          |> put_flash(:info, message)
          |> hide_and_reset_modal()
          |> assign(lab_test_saved_state: nil)

        send_update(LabTestsTab,
          id: socket.assigns.lab_tests_tab_id,
          command: :refresh,
          restore_state: saved_state
        )

        {:noreply, socket}

      {:error, changeset} ->
        socket = assign(socket, changeset: changeset)
        {:noreply, socket}
    end
  end

  @impl true
  def handle_event("save_test_item", %{"item" => item_attrs}, socket) do
    case LabTests.add_item_to_test(
           socket.assigns.selected_test_for_modal.id,
           item_attrs,
           socket.assigns.current_user
         ) do
      {:ok, _item} ->
        message = gettext("Service added to test successfully.")

        socket =
          socket
          |> put_flash(:info, message)
          |> hide_and_reset_modal()

        send_update(LabTestsTab,
          id: socket.assigns.lab_tests_tab_id,
          command: :refresh
        )

        {:noreply, socket}

      {:error, _changeset} ->
        socket = put_flash(socket, :error, gettext("Could not add service."))
        {:noreply, socket}
    end
  end

  @impl true
  def handle_event("update_test_item", %{"lab_test_item" => item_attrs}, socket) do
    item = socket.assigns.selected_test_item_for_modal
    current_user = socket.assigns.current_user

    case LabTests.update_lab_test_item(item, item_attrs, current_user) do
      {:ok, _updated_item} ->
        message = gettext("Test item updated successfully.")

        socket =
          socket
          |> put_flash(:info, message)
          |> hide_and_reset_modal()

        send_update(LabTestsTab,
          id: socket.assigns.lab_tests_tab_id,
          command: :refresh
        )

        {:noreply, socket}

      {:error, changeset} ->
        socket = assign(socket, changeset: changeset)
        {:noreply, socket}
    end
  end

  @impl true
  def handle_event("search_laboratory_services", %{"search" => %{"query" => query}}, socket) do
    services =
      if String.trim(query) == "",
        do: [],
        else:
          LaboratoryServicesNomenclature.list_laboratory_services(%{
            "name" => query,
            "page_size" => 100
          }).entries

    {:noreply, assign(socket, laboratory_services: services, services_search_query: query)}
  end

  @impl true
  def handle_event("select_service", %{"id" => id}, socket) do
    {:noreply, assign(socket, selected_service_id: String.to_integer(id))}
  end

  @impl true
  def handle_info(
        {HospitalManagerWeb.Live.Components.SelectionPopUp, :close_popup},
        socket
      ) do
    if socket.assigns.show_diagnosis_popup do
      {:noreply, assign(socket, show_diagnosis_popup: false)}
    else
      {:noreply, socket}
    end
  end

  @impl true
  def handle_info(
        {HospitalManagerWeb.Live.Components.SelectionPopUp,
         {:item_selected, %{id: id, name: _name}}},
        socket
      ) do
    if socket.assigns.show_diagnosis_popup do
      {:noreply, assign(socket, selected_diagnosis_id: id, show_diagnosis_popup: false)}
    else
      {:noreply, socket}
    end
  end

  @impl true
  def handle_info({:lab_test_edit, test_id, query_params, view_mode}, socket) do
    test = LabTests.get_lab_test!(test_id)
    changeset = LabTests.change_lab_test(test, %{}, socket.assigns.current_user)

    socket =
      socket
      |> assign(
        show_modal: true,
        modal_type: :test_form,
        modal_title: gettext("Edit Lab Test"),
        changeset: changeset,
        selected_test_for_modal: test,
        lab_test_saved_state: %{
          query_params: query_params,
          view_mode: view_mode
        }
      )

    {:noreply, socket}
  end

  # --- Private Helper Functions ---

  defp hide_and_reset_modal(socket) do
    assign(socket,
      show_modal: false,
      modal_type: nil,
      changeset: nil,
      selected_log_for_modal: nil,
      selected_log_item_for_modal: nil,
      selected_diagnosis_for_modal: nil,
      selected_test_for_modal: nil,
      selected_test_item_for_modal: nil,
      pharmacy_items: [],
      search_query: "",
      show_diagnosis_popup: false,
      selected_diagnosis_id: nil,
      diagnosis_input_mode: :existing,
      laboratory_services: [],
      services_search_query: "",
      selected_service_id: nil,
      add_type: "individual",
      selected_package: nil
    )
  end

  defp assign_patch_return_to(socket, all_url_params, url) do
    clean_query_params = Map.drop(all_url_params, ["action", "log_id", "item_id"])
    path = URI.parse(url).path
    patch_return_to = path <> "?" <> URI.encode_query(clean_query_params)
    assign(socket, :patch_return_to, patch_return_to)
  end

  defp maybe_add_diagnosis_id(params, nil), do: params

  defp maybe_add_diagnosis_id(params, diagnosis_id) do
    if Map.get(params, "diagnosis_id") in [nil, ""],
      do: Map.put(params, "diagnosis_id", to_string(diagnosis_id)),
      else: params
  end

  defp get_selected_diagnosis_display(nil), do: ""

  defp get_selected_diagnosis_display(diagnosis_id) do
    case HospitalManager.DiagnosesNomenclature.get_diagnosis(diagnosis_id) do
      nil ->
        ""

      diagnosis ->
        "#{diagnosis.code} - #{diagnosis.name}"
    end
  end

  defp generate_mock_clinical_notes(hosp) do
    base_time_utc = DateTime.utc_now() |> DateTime.truncate(:second)

    department_name = if hosp.department, do: hosp.department.name, else: "Unknown Department"

    doctor_name =
      case hosp do
        %{doctor: %{medical_doctor: %{full_name: name}}} when not is_nil(name) ->
          name

        _ ->
          "Unknown Doctor"
      end

    [
      %{
        id: 1,
        event_type: "Admission",
        icon: "hero-inbox-arrow-down",
        description: "Patient admitted to #{department_name}",
        notes: "Initial assessment completed. Patient is stable.",
        occurred_at: base_time_utc,
        author: doctor_name
      },
      %{
        id: 2,
        event_type: "Observation",
        icon: "hero-eye",
        description: "Vitals check",
        notes: "Blood pressure: 120/80 mmHg, Heart rate: 72 bpm.",
        occurred_at: DateTime.add(base_time_utc, -6 * 60 * 60, :second),
        author: "Nurse Jane Doe"
      },
      %{
        id: 3,
        event_type: "Medication",
        icon: "hero-beaker",
        description: "Administered Paracetamol",
        notes: "500mg administered for headache.",
        occurred_at: DateTime.add(base_time_utc, -4 * 60 * 60, :second),
        author: "Nurse Jane Doe"
      },
      %{
        id: 4,
        event_type: "Procedure",
        icon: "hero-clipboard-document-check",
        description: "X-Ray performed",
        notes: "Chest X-ray results show no abnormalities.",
        occurred_at: DateTime.add(base_time_utc, 2 * 60 * 60, :second),
        author: doctor_name
      }
    ]
    |> Enum.sort_by(& &1.occurred_at, {:desc, DateTime})
  end

  defp generate_mock_prescribed_drugs(hosp) do
    [
      %{
        id: 1,
        drug_name: "Lisinopril",
        dosage: "10mg",
        frequency: "Once daily",
        start_date: hosp.admission_date,
        end_date: Date.add(hosp.admission_date, 30),
        status: :active
      },
      %{
        id: 2,
        drug_name: "Metformin",
        dosage: "500mg",
        frequency: "Twice daily with meals",
        start_date: hosp.admission_date,
        end_date: Date.add(hosp.admission_date, 30),
        status: :active
      },
      %{
        id: 3,
        drug_name: "Atorvastatin",
        dosage: "20mg",
        frequency: "Once daily at bedtime",
        start_date: Date.add(hosp.admission_date, -5),
        end_date: Date.add(hosp.admission_date, 5),
        status: :finished
      },
      %{
        id: 4,
        drug_name: "Aspirin",
        dosage: "81mg",
        frequency: "Once daily",
        start_date: hosp.admission_date,
        end_date: nil,
        status: :ongoing
      }
    ]
  end
end
