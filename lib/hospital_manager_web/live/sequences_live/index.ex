defmodule HospitalManagerWeb.SequencesLive.Index do
  use HospitalManagerWeb, :live_view
  import Ecto.Query, warn: false
  import HospitalManagerWeb.CoreComponents
  import HospitalManager.Utils.LiveViewHelpers

  # Use a function to return doc types so gettext/1 is available at runtime
  defp doc_types do
    [
      {gettext("Invoice"), "invoice"},
      {gettext("Contract Number"), "contract_number"},
      {gettext("Order"), "order"},
      {gettext("Hospitalisation"), "hospitalisation"},
      {gettext("Lab Test"), "lab_test"}
    ]
  end

  alias HospitalManager.Sequences
  alias HospitalManager.Sequences.Sequence
  alias HospitalManager.Utils.BreadcrumbHelper
  alias HospitalManagerWeb.Live.Components.ModalFormComponent

  @moduledoc """
  LiveView for managing document sequences in the Hospital Manager.

  This module provides a CRUD interface for sequence management, allowing administrators
  to configure document number generation for various document types throughout the system.
  It leverages Phoenix LiveView for real-time updates, dynamic filtering, sorting, and pagination.

  Features:
  - List, filter, sort, and paginate sequences in a data grid
  - Add, edit, and delete sequences using a modal form component
  - Preview next generated numbers
  - Generate test numbers for validation
  - Real-time filtering by document type and prefix
  - Consistent, modern UI/UX with i18n support via Gettext

  Intended for use in the admin interface for system configuration.
  """

  @per_page 15

  @impl true
  def mount(params, session, socket) do
    current_user = Map.get(session, "current_user")

    filters = [
      %{
        label: gettext("Document Type"),
        field: :search_doc_type,
        placeholder: gettext("Document type...")
      },
      %{label: gettext("Prefix"), field: :search_prefix, placeholder: gettext("Prefix...")}
    ]

    initial_filters = %{
      "search_doc_type" => "",
      "search_prefix" => "",
      "search_inserted_by" => "",
      "search_updated_by" => ""
    }

    search_form = to_form(initial_filters, as: :filters)

    socket =
      socket
      |> BreadcrumbHelper.assign_breadcrumbs(__MODULE__, :index, params)
      |> assign(:current_user, current_user)
      |> assign(:page_number, 1)
      |> assign(:filters, initial_filters)
      |> assign(:sort_by, :doc_type)
      |> assign(:sort_direction, :asc)
      |> assign(:current_path, "/backoffice/admin/sequences")
      |> assign(:query_params, %{})
      |> assign(:filters_config, filters)
      |> assign(:search_form, search_form)
      |> assign(:on_clear_path, "/backoffice/admin/sequences")
      |> assign(:on_clear_event, "clear_search")
      |> assign(:modal_action, nil)
      |> assign(:modal_sequence, nil)
      |> assign(:modal_changeset, nil)
      |> assign(:test_number_result, nil)
      |> assign(:actions, [])
      |> assign(:show_row_number, false)
      |> assign(:row_id, fn sequence -> "sequence-#{sequence.id}" end)
      |> load_page()

    {:ok, socket}
  end

  @impl true
  def handle_event("sort", %{"field" => field_str}, socket) do
    field = String.to_atom(field_str)

    sort_direction =
      if socket.assigns.sort_by == field and socket.assigns.sort_direction == :asc do
        :desc
      else
        :asc
      end

    query_params =
      Map.merge(socket.assigns.query_params, %{
        "sort_by" => field_str,
        "sort_direction" => Atom.to_string(sort_direction)
      })

    {:noreply, push_patch(socket, to: ~p"/backoffice/admin/sequences?#{query_params}")}
  end

  @impl true
  def handle_event("search", %{"filters" => filters}, socket) do
    cleaned_params = Enum.reject(filters, fn {_k, v} -> v in [nil, ""] end) |> Map.new()

    all_params =
      Map.merge(
        %{
          "sort_by" => Atom.to_string(socket.assigns.sort_by),
          "sort_direction" => Atom.to_string(socket.assigns.sort_direction)
        },
        cleaned_params
      )

    {:noreply, push_patch(socket, to: ~p"/backoffice/admin/sequences?#{all_params}")}
  end

  def handle_event("search", params, socket) do
    filters = %{
      "search_doc_type" =>
        Map.get(params, "search_doc_type") || Map.get(params, "filters", %{})["search_doc_type"] ||
          "",
      "search_prefix" =>
        Map.get(params, "search_prefix") || Map.get(params, "filters", %{})["search_prefix"] || "",
      "search_inserted_by" =>
        Map.get(params, "search_inserted_by") ||
          Map.get(params, "filters", %{})["search_inserted_by"] || "",
      "search_updated_by" =>
        Map.get(params, "search_updated_by") ||
          Map.get(params, "filters", %{})["search_updated_by"] || ""
    }

    cleaned_params = Enum.reject(filters, fn {_k, v} -> v in [nil, ""] end) |> Map.new()

    all_params =
      Map.merge(
        %{
          "sort_by" => Atom.to_string(socket.assigns.sort_by),
          "sort_direction" => Atom.to_string(socket.assigns.sort_direction)
        },
        cleaned_params
      )

    {:noreply, push_patch(socket, to: ~p"/backoffice/admin/sequences?#{all_params}")}
  end

  @impl true
  def handle_event("clear_test_result", _params, socket) do
    {:noreply, assign(socket, :test_number_result, nil)}
  end

  @impl true
  def handle_event("clear_search", _params, socket) do
    {:noreply, push_patch(socket, to: ~p"/backoffice/admin/sequences")}
  end

  @impl true
  def handle_event("generate_test_number", %{"doc_type" => doc_type}, socket) do
    case Sequences.get_sequence_by_doc_type(doc_type) do
      nil ->
        {:noreply,
         put_flash(
           socket,
           :error,
           gettext("Sequence not found for document type: %{doc_type}", doc_type: doc_type)
         )}

      sequence ->
        next_value = (sequence.current_value || sequence.initial_value) + sequence.increment
        formatted_number = Sequences.format_sequence_number(sequence, next_value)

        {:noreply,
         socket
         |> assign(:test_number_result, %{doc_type: doc_type, number: formatted_number})
         |> put_flash(
           :info,
           gettext("Next number for %{doc_type} would be: %{number}",
             doc_type: doc_type,
             number: formatted_number
           )
         )}
    end
  end

  @impl true
  def handle_event("generate_number", %{"doc_type" => doc_type}, socket) do
    case Sequences.get_next_number(doc_type) do
      {:ok, generated_number} ->
        {:noreply,
         socket
         |> put_flash(
           :info,
           gettext("Generated number: %{number}", number: generated_number)
         )
         |> load_page()}

      {:error, :sequence_not_found} ->
        {:noreply,
         put_flash(
           socket,
           :error,
           gettext("Sequence not found for document type: %{doc_type}", doc_type: doc_type)
         )}

      {:error, _} ->
        {:noreply, put_flash(socket, :error, gettext("Error generating number"))}
    end
  end

  @impl true
  def handle_event("delete", %{"id" => encrypted_id}, socket) do
    case decrypt_id(encrypted_id) do
      {:ok, id} ->
        sequence = Sequences.get_sequence!(id)

        case Sequences.delete_sequence(sequence, socket.assigns.current_user) do
          {:ok, _} ->
            {:noreply,
             socket
             |> put_flash(:info, gettext("Sequence deleted successfully"))
             |> load_page()}

          {:error, _} ->
            {:noreply, put_flash(socket, :error, gettext("Error deleting sequence"))}
        end

      {:error, :invalid} ->
        {:noreply, put_flash(socket, :error, gettext("Something went wrong. Please try again."))}
    end
  end

  @impl true
  def handle_info({ModalFormComponent, {:saved, _sequence}}, socket) do
    current_filters = socket.assigns.filters

    return_params =
      Map.merge(current_filters, %{
        "page" => to_string(socket.assigns.page_number),
        "sort_by" => Atom.to_string(socket.assigns.sort_by),
        "sort_direction" => Atom.to_string(socket.assigns.sort_direction)
      })

    {:noreply,
     socket
     |> put_flash(:info, gettext("Sequence saved successfully"))
     |> push_patch(to: ~p"/backoffice/admin/sequences?#{return_params}")
     |> load_page()}
  end

  @impl true
  def handle_params(params, _uri, socket) do
    socket =
      BreadcrumbHelper.assign_breadcrumbs(
        socket,
        __MODULE__,
        socket.assigns.live_action,
        params
      )

    view_params = parse_view_params(params)
    modal_data = handle_modal_action(params, socket.assigns.current_user)

    search_form = to_form(view_params.filters, as: :filters)
    query_params = build_query_params(view_params)

    socket =
      socket
      |> assign(view_params)
      |> assign(modal_data)
      |> assign(search_form: search_form, query_params: query_params)
      |> load_page()

    {:noreply, socket}
  end

  defp parse_view_params(params) do
    filter_keys = [
      "search_doc_type",
      "search_prefix",
      "search_inserted_by",
      "search_updated_by"
    ]

    filters =
      Enum.into(filter_keys, %{}, fn key ->
        {key, params[key] || ""}
      end)

    %{
      page_number: String.to_integer(params["page"] || "1"),
      sort_by: String.to_atom(params["sort_by"] || "doc_type"),
      sort_direction: if(params["sort_direction"] == "desc", do: :desc, else: :asc),
      filters: filters
    }
  end

  defp build_query_params(%{
         filters: filters,
         page_number: page,
         sort_by: sort_by,
         sort_direction: sort_dir
       }) do
    Map.merge(filters, %{
      "page" => Integer.to_string(page),
      "sort_by" => Atom.to_string(sort_by),
      "sort_direction" => Atom.to_string(sort_dir)
    })
  end

  defp handle_modal_action(params, current_user) do
    case params["action"] do
      "new" ->
        open_new_sequence_modal(current_user)

      "edit" ->
        open_edit_sequence_modal(params["id"], current_user)

      _ ->
        %{modal_action: nil, modal_sequence: nil, modal_changeset: nil}
    end
  end

  defp open_new_sequence_modal(current_user) do
    seq = %Sequence{}
    changeset = Sequences.change_sequence(seq, %{}, current_user)
    %{modal_action: :new, modal_sequence: seq, modal_changeset: changeset}
  end

  defp open_edit_sequence_modal(nil, _current_user),
    do: %{modal_action: nil, modal_sequence: nil, modal_changeset: nil}

  defp open_edit_sequence_modal(id, current_user) do
    with {:ok, decrypted_id} <- decrypt_id(id),
         %Sequence{} = seq <- Sequences.get_sequence!(decrypted_id) do
      changeset = Sequences.change_sequence(seq, %{}, current_user)
      %{modal_action: :edit, modal_sequence: seq, modal_changeset: changeset}
    else
      _error -> %{modal_action: nil, modal_sequence: nil, modal_changeset: nil}
    end
  end

  defp load_page(socket) do
    %{
      page_number: page_number,
      filters: filters,
      sort_by: sort_by,
      sort_direction: sort_direction
    } = socket.assigns

    params =
      Map.merge(filters, %{
        "page" => page_number,
        "page_size" => @per_page,
        "sort_by" => Atom.to_string(sort_by),
        "sort_direction" => Atom.to_string(sort_direction)
      })

    page = Sequences.list_sequences_paginated(params)

    columns = [
      %{
        header: gettext("Document Type"),
        field: :doc_type,
        component: fn %{row: sequence} -> sequence.doc_type end
      },
      %{
        header: gettext("Prefix"),
        field: :prefix,
        component: fn %{row: sequence} ->
          if sequence.prefix == "", do: gettext("(no prefix)"), else: sequence.prefix
        end
      },
      %{
        header: gettext("Current Value"),
        field: :current_value,
        component: fn %{row: sequence} ->
          sequence.current_value || sequence.initial_value
        end
      },
      %{
        header: gettext("Next Number Preview"),
        field: :next_preview,
        component: fn %{row: sequence} ->
          next_value = (sequence.current_value || sequence.initial_value) + sequence.increment
          Sequences.format_sequence_number(sequence, next_value)
        end
      },
      %{
        header: gettext("Initial Value"),
        field: :initial_value,
        component: fn %{row: sequence} -> sequence.initial_value end
      },
      %{
        header: gettext("Increment"),
        field: :increment,
        component: fn %{row: sequence} -> sequence.increment end
      },
      %{
        header: gettext("Number Length"),
        field: :num_length,
        component: fn %{row: sequence} ->
          if sequence.num_length, do: sequence.num_length, else: gettext("Auto")
        end
      }
    ]

    actions = [
      %{
        component: fn assigns ->
          ~H"""
          <button
            type="button"
            phx-click="generate_test_number"
            phx-value-doc_type={@row.doc_type}
            class="text-green-600 hover:text-green-900 font-medium"
            title={gettext("Test next number")}
          >
            <.icon name="hero-play" class="w-4 h-4" />
          </button>
          """
        end
      },
      %{
        component: fn assigns ->
          ~H"""
          <button
            type="button"
            phx-click="generate_number"
            phx-value-doc_type={@row.doc_type}
            class="text-emerald-600 hover:text-emerald-900 font-medium"
            title={gettext("Generate next number")}
          >
            <.icon name="hero-document-plus" class="w-4 h-4" />
          </button>
          """
        end
      },
      %{
        component: fn assigns ->
          current_page = socket.assigns.page_number
          current_filters = socket.assigns.filters
          current_sort_by = socket.assigns.sort_by
          current_sort_direction = socket.assigns.sort_direction

          encrypted_id = encrypt_id(assigns.row.id)

          edit_params =
            Map.merge(current_filters, %{
              "page" => to_string(current_page),
              "action" => "edit",
              "id" => encrypted_id,
              "sort_by" => Atom.to_string(current_sort_by),
              "sort_direction" => Atom.to_string(current_sort_direction)
            })

          edit_path = ~p"/backoffice/admin/sequences?#{edit_params}"

          assigns = assign(assigns, :edit_path, edit_path)

          ~H"""
          <.link patch={@edit_path} class="text-blue-600 hover:text-blue-800" title={gettext("Edit")}>
            <.icon name="hero-pencil-solid" class="w-4 h-4" />
          </.link>
          """
        end
      },
      %{
        component: fn assigns ->
          assigns = assign(assigns, :encrypted_id, encrypt_id(assigns.row.id))

          ~H"""
          <button
            phx-click="delete"
            phx-value-id={@encrypted_id}
            data-confirm={gettext("Are you sure you want to delete this sequence?")}
            class="text-red-600 hover:text-red-800"
            title={gettext("Delete")}
          >
            <.icon name="hero-trash-solid" class="w-4 h-4" />
          </button>
          """
        end
      }
    ]

    assign(socket,
      rows: page.entries,
      page: page,
      columns: columns,
      actions: actions
    )
  end
end
