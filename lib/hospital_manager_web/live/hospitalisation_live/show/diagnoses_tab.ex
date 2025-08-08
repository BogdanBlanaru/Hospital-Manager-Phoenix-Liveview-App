defmodule HospitalManagerWeb.HospitalisationLive.Show.DiagnosesTab do
  @moduledoc """
  A LiveComponent that renders the diagnoses for a specific hospitalisation.
  It handles listing diagnoses in different layouts based on hospitalisation type
  (day vs continuous) and provides CRUD operations for diagnoses.
  """
  use HospitalManagerWeb, :live_component
  use Gettext, backend: HospitalManagerWeb.Gettext

  alias HospitalManager.HospitalisationDiagnoses
  alias HospitalManager.Utils.LiveViewHelpers
  alias HospitalManager.Utils.SelectOptions

  @impl true
  def mount(socket) do
    {:ok,
     socket
     |> assign(
       page: nil,
       view_mode: :grouped,
       diagnoses_by_type: %{},
       sort_by: :diagnosis_type,
       sort_direction: :asc,
       query_params: %{},
       search_form: to_form(%{}, as: "search"),
       filters: text_filters(),
       dropdowns: dropdown_filters(),
       patch_return_to: "#"
     )}
  end

  @impl true
  def update(assigns, socket) do
    socket = assign(socket, assigns)

    should_refresh =
      is_nil(socket.assigns.page) or Map.get(assigns, :command) == :refresh

    if should_refresh do
      socket
      |> refetch_data()
      |> then(&{:ok, &1})
    else
      {:ok, socket}
    end
  end

  defp refetch_data(socket) do
    case socket.assigns.view_mode do
      :grouped ->
        diagnoses_by_type =
          HospitalisationDiagnoses.list_diagnoses_for_hospitalisation(
            socket.assigns.hospitalisation.id
          )

        assign(socket, diagnoses_by_type: diagnoses_by_type)

      :list ->
        page =
          HospitalisationDiagnoses.list_hospitalisation_diagnoses(
            socket.assigns.hospitalisation.id,
            socket.assigns.query_params
          )

        assign(socket, page: page)
    end
  end

  # --- Event Handling ---
  @impl true
  def handle_event("toggle_view", %{"mode" => mode}, socket) do
    new_mode = String.to_atom(mode)
    socket = assign(socket, view_mode: new_mode) |> refetch_data()
    {:noreply, socket}
  end

  @impl true
  def handle_event("delete", %{"id" => encrypted_id}, socket) do
    id = LiveViewHelpers.decrypt_id!(encrypted_id)
    diagnosis_to_delete = HospitalisationDiagnoses.get_hospitalisation_diagnosis!(id)

    case HospitalisationDiagnoses.delete_hospitalisation_diagnosis(diagnosis_to_delete) do
      {:ok, _} ->
        socket
        |> put_flash(:info, gettext("Diagnosis removed successfully."))
        |> refetch_data()
        |> then(&{:noreply, &1})

      {:error, _} ->
        {:noreply, put_flash(socket, :error, gettext("Failed to remove diagnosis."))}
    end
  end

  @impl true
  def handle_event("sort", %{"field" => field_str}, socket) do
    new_sort_dir =
      if field_str == to_string(socket.assigns.sort_by) do
        if socket.assigns.sort_direction == :asc, do: :desc, else: :asc
      else
        :asc
      end

    new_query_params =
      Map.merge(socket.assigns.query_params, %{
        "sort_by" => field_str,
        "sort_direction" => to_string(new_sort_dir)
      })

    page =
      HospitalisationDiagnoses.list_hospitalisation_diagnoses(
        socket.assigns.hospitalisation.id,
        new_query_params
      )

    {:noreply,
     assign(socket,
       page: page,
       sort_by: String.to_atom(field_str),
       sort_direction: new_sort_dir,
       query_params: new_query_params
     )}
  end

  @impl true
  def handle_event("search", search_params, socket) when is_map(search_params) do
    params = Map.drop(search_params, ["_target"])

    sort_opts = Map.take(socket.assigns.query_params, ["sort_by", "sort_direction"])
    search_opts = Enum.reject(params, fn {_, v} -> v == "" end) |> Map.new()
    new_query_params = Map.merge(sort_opts, search_opts)

    page =
      HospitalisationDiagnoses.list_hospitalisation_diagnoses(
        socket.assigns.hospitalisation.id,
        new_query_params
      )

    search_form = to_form(params, as: "search")

    {:noreply,
     assign(socket,
       page: page,
       query_params: new_query_params,
       search_form: search_form
     )}
  end

  @impl true
  def handle_event("clear_search", _, socket) do
    query_params = %{}

    page =
      HospitalisationDiagnoses.list_hospitalisation_diagnoses(
        socket.assigns.hospitalisation.id,
        query_params
      )

    {:noreply,
     socket
     |> assign(
       page: page,
       query_params: query_params,
       search_form: to_form(%{}, as: "search"),
       sort_by: :diagnosis_type,
       sort_direction: :asc
     )}
  end

  @impl true
  def handle_event("paginate", %{"page" => page_str}, socket) do
    page = String.to_integer(page_str)
    new_query_params = Map.put(socket.assigns.query_params, "page", page)

    new_page =
      HospitalisationDiagnoses.list_hospitalisation_diagnoses(
        socket.assigns.hospitalisation.id,
        new_query_params
      )

    {:noreply, assign(socket, page: new_page, query_params: new_query_params)}
  end

  # --- Private Helpers ---

  defp text_filters do
    [
      %{
        label: gettext("Code"),
        field: :search_code,
        placeholder: gettext("Diagnosis code..."),
        type: "text"
      },
      %{
        label: gettext("Name"),
        field: :search_name,
        placeholder: gettext("Diagnosis name..."),
        type: "text"
      }
    ]
  end

  defp dropdown_filters do
    [
      %{
        label: gettext("Type"),
        field: :search_type,
        options: [
          {gettext("All Types"), ""} | SelectOptions.translated_diagnosis_type_options()
        ]
      }
    ]
  end

  defp list_columns do
    [
      %{
        header: gettext("Type"),
        component: &type_cell/1,
        key: :diagnosis_type,
        field: :diagnosis_type
      },
      %{
        header: gettext("Code"),
        component: &code_cell/1,
        key: :code,
        field: :diagnosis_code
      },
      %{
        header: gettext("Diagnosis"),
        component: &diagnosis_cell/1,
        key: :name,
        td_class: "px-2 py-1.5 font-medium text-gray-800",
        field: :diagnosis_name
      },
      %{
        header: gettext("Notes"),
        component: &text_cell/1,
        key: :notes,
        field: :notes
      }
    ]
  end

  defp diagnosis_actions do
    [
      %{
        component: &edit_action_component/1,
        event: "edit_diagnosis",
        value_key: :id,
        title: gettext("Edit")
      },
      %{
        component: &delete_action_component/1
      }
    ]
  end

  # Cell Components
  defp type_cell(assigns) do
    ~H"""
    <span class={"inline-flex items-center px-2 py-1 rounded-full text-xs font-medium #{type_color(@row.diagnosis_type)}"}>
      {format_diagnosis_type(@row.diagnosis_type)}
    </span>
    """
  end

  defp code_cell(assigns) do
    ~H"""
    <div class="font-mono text-sm bg-gray-100 px-2 py-1 rounded">
      {display_code(@row)}
    </div>
    """
  end

  defp diagnosis_cell(assigns) do
    ~H"""
    <div class="max-w-xs">
      <div class="font-medium text-gray-900 truncate" title={display_name(@row)}>
        {display_name(@row)}
      </div>
    </div>
    """
  end

  defp text_cell(assigns) do
    ~H"""
    <span class="text-sm text-gray-600">
      {Map.get(@row, @key) || "-"}
    </span>
    """
  end

  # Action Components
  defp edit_action_component(assigns) do
    ~H"""
    <.link
      phx-click={@row_action.event}
      phx-value-id={LiveViewHelpers.encrypt_id(Map.get(@row, @row_action.value_key))}
      class="text-blue-500 hover:text-blue-700"
      title={@row_action.title}
    >
      <.icon name="hero-pencil-solid" class="w-4 h-4" />
    </.link>
    """
  end

  defp delete_action_component(assigns) do
    ~H"""
    <.link
      phx-click="delete"
      phx-value-id={LiveViewHelpers.encrypt_id(@row.id)}
      data-confirm={gettext("Are you sure you want to delete this diagnosis?")}
      phx-target={@target}
      class="text-red-500 hover:text-red-700"
      title={gettext("Delete")}
    >
      <.icon name="hero-trash-solid" class="w-4 h-4" />
    </.link>
    """
  end

  # Helper Functions
  defp type_color("internal"), do: "bg-blue-100 text-blue-800"
  defp type_color("principal"), do: "bg-green-100 text-green-800"
  defp type_color("principal_2"), do: "bg-green-100 text-green-800"
  defp type_color("discharge"), do: "bg-purple-100 text-purple-800"
  defp type_color("72_hour"), do: "bg-orange-100 text-orange-800"
  defp type_color("secondary"), do: "bg-gray-100 text-gray-800"
  defp type_color(_), do: "bg-indigo-100 text-indigo-800"

  defp format_diagnosis_type("internal"), do: gettext("Internal")
  defp format_diagnosis_type("principal"), do: gettext("Principal")
  defp format_diagnosis_type("principal_2"), do: gettext("Principal 2")
  defp format_diagnosis_type("discharge"), do: gettext("Discharge")
  defp format_diagnosis_type("72_hour"), do: gettext("72 Hour")
  defp format_diagnosis_type("secondary"), do: gettext("Secondary")
  defp format_diagnosis_type(type), do: Phoenix.Naming.humanize(type)

  defp display_code(row) do
    cond do
      row.diagnosis && row.diagnosis.code -> row.diagnosis.code
      row.custom_code -> row.custom_code
      true -> "-"
    end
  end

  defp display_name(row) do
    cond do
      row.diagnosis && row.diagnosis.name -> row.diagnosis.name
      row.custom_name -> row.custom_name
      true -> "-"
    end
  end

  defp get_primary_code(diagnosis) do
    case display_code(diagnosis) do
      code when is_binary(code) ->
        case String.split(code, ".") do
          [primary | _] -> primary
          _ -> code
        end

      _ ->
        "-"
    end
  end

  defp get_secondary_code(diagnosis) do
    case display_code(diagnosis) do
      code when is_binary(code) ->
        case String.split(code, ".") do
          [_, secondary | _] -> secondary
          _ -> "-"
        end

      _ ->
        "-"
    end
  end

  def build_page_from_list(list) do
    count = Enum.count(list)

    %Scrivener.Page{
      entries: list,
      page_number: 1,
      page_size: if(count > 0, do: count, else: 1),
      total_entries: count,
      total_pages: 1
    }
  end
end
