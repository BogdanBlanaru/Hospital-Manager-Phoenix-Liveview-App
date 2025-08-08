defmodule HospitalManager.ImportHandler do
  @moduledoc """
  Generic import handler for nomenclature XML imports (drugs, specialities, etc).
  Handles upload, file copy, Oban job enqueue, PubSub subscription, and flash messaging.
  """

  alias Phoenix.LiveView
  import Phoenix.Component, only: [assign: 3]

  @doc """
  Consumes the uploaded entry, copies it to a temp location, and enqueues the Oban job.
  Expects:
    - socket: the LiveView socket
    - entry: the uploaded file entry
    - opts: [worker: ObanWorkerModule, pubsub_topic: topic, resource_label: string]
  Returns {:ok, socket}.
  """
  def handle_upload_and_enqueue(socket, entry, _opts) do
    LiveView.consume_uploaded_entry(socket, entry, fn meta ->
      process_uploaded_entry(meta.path, entry.client_name)
    end)

    {:ok, socket}
  end

  defp process_uploaded_entry(lv_temp_path, original_filename) do
    if lv_temp_path && File.exists?(lv_temp_path) do
      copy_file_for_worker(self(), lv_temp_path, original_filename)
    else
      send(
        self(),
        {:import_setup_error, "Could not access uploaded file path for: #{original_filename}"}
      )

      {:ok, :file_path_unavailable_in_consume}
    end
  end

  defp copy_file_for_worker(pid, lv_temp_path, original_filename) do
    unique_prefix = DateTime.to_unix(DateTime.utc_now(), :microsecond)
    safe_original_filename = String.replace(original_filename, ~r/[^A-Za-z0-9._-]/, "_")
    worker_filename = "#{unique_prefix}-#{safe_original_filename}"
    persistent_temp_path = Path.join(System.tmp_dir!(), worker_filename)

    case File.cp(lv_temp_path, persistent_temp_path) do
      :ok ->
        send(pid, {:prepare_oban_job_with_copied_file, persistent_temp_path, original_filename})
        {:ok, :file_copied_and_job_prep_messaged}

      {:error, reason} ->
        send(
          pid,
          {:import_file_copy_error, "Failed to prepare file for import: #{inspect(reason)}",
           original_filename}
        )

        {:ok, :file_copy_failed_in_consume}
    end
  end

  @doc """
  Enqueues the Oban job for importing nomenclature.
  Expects opts: [worker: ObanWorkerModule, resource_label: string]
  Returns {:ok, job} or {:error, reason}.
  """
  def enqueue_oban_job(_socket, copied_file_path, original_filename, opts) do
    worker = Keyword.fetch!(opts, :worker)
    job_args = %{"file_path" => copied_file_path, "original_filename" => original_filename}

    case worker.new(job_args) |> Oban.insert() do
      {:ok, oban_job} ->
        {:ok, oban_job}

      {:error, changeset_or_error} ->
        File.rm(copied_file_path)
        {:error, changeset_or_error}
    end
  end

  @doc """
  Subscribe to the import PubSub topic.
  """
  def subscribe_pubsub(socket, pubsub_topic) do
    if LiveView.connected?(socket),
      do: HospitalManagerWeb.Endpoint.subscribe(pubsub_topic)

    socket
  end

  @doc """
  Handle PubSub broadcast for import status and show a global flash.
  Expects opts: [load_page_fun: (socket -> socket)]
  """
  def handle_pubsub_broadcast(%{payload: %{status: status, message: message}}, socket, opts) do
    load_page_fun = Keyword.fetch!(opts, :load_page_fun)

    socket
    |> assign(:background_import_active, false)
    |> LiveView.put_flash(
      (status == :ok && :info) || (status == :warning && :warning) || :error,
      message
    )
    |> load_page_fun.()
    |> then(&{:noreply, &1})
  end
end
