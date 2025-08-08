defmodule HospitalManager.Workers.SpecialitiesImportWorker do
  @moduledoc """
  An Oban worker responsible for importing XML specialities data in the background.
  Handles file reading, parsing, data upsertion, and status notifications.
  """
  use Oban.Worker, queue: :xml_import, max_attempts: 3

  alias HospitalManager.Parsers.SpecialitiesParser
  alias HospitalManager.SpecialitiesNomenclature, as: Nomenclature
  alias HospitalManagerWeb.Endpoint
  require Logger

  @pubsub_topic "oban_import_status_specialities"

  @impl Oban.Worker
  def perform(%Oban.Job{
        args: %{"file_path" => file_path, "original_filename" => original_filename},
        attempt: attempt,
        max_attempts: job_max_attempts
      }) do
    Logger.info(
      "Oban Worker (Attempt #{attempt}/#{job_max_attempts}): Starting XML import for #{original_filename} from path: #{file_path}"
    )

    with true <- File.exists?(file_path) || {:error, :file_missing},
         {:ok, specialities} <- read_and_parse_xml(file_path, original_filename, attempt),
         :ok <-
           handle_specialities(
             specialities,
             original_filename,
             file_path,
             attempt,
             job_max_attempts
           ) do
      :ok
    else
      {:error, :file_missing} ->
        handle_file_missing_error(original_filename, attempt, job_max_attempts)

      {:error, reason} ->
        handle_processing_error(reason, original_filename, attempt, job_max_attempts)
    end
  end

  defp read_and_parse_xml(file_path, original_filename, attempt) do
    case SpecialitiesParser.parse_file(file_path) do
      {:ok, specialities} ->
        {:ok, specialities}

      {:error, reason} ->
        error_message =
          "Critical error during file read/parse for import of #{original_filename} (Attempt #{attempt}): #{inspect(reason)}"

        {:error, error_message}
    end
  end

  defp handle_specialities([], original_filename, file_path, _attempt, _max_attempts) do
    Logger.info("Oban Worker: No specialities data found in XML #{original_filename}.")

    Endpoint.broadcast(@pubsub_topic, "import_finished", %{
      status: :warning,
      message: "Import for #{original_filename} completed: No specialities data found.",
      count: 0,
      topic: @pubsub_topic
    })

    delete_temporary_file_on_final_success(file_path, original_filename)
    :ok
  end

  defp handle_specialities(specialities, original_filename, file_path, _attempt, _max_attempts) do
    Logger.info(
      "Oban Worker: Parsed #{Enum.count(specialities)} specialities from #{original_filename}. Starting upsert..."
    )

    case Nomenclature.upsert_specialities(specialities) do
      {:ok, successful_count, []} ->
        handle_upsert_success(successful_count, original_filename, file_path)

      {:ok, successful_count, failed_batches_info} ->
        handle_upsert_partial_success(
          successful_count,
          failed_batches_info,
          original_filename,
          file_path
        )
    end
  end

  defp handle_upsert_success(successful_count, original_filename, file_path) do
    Logger.info(
      "Oban Worker: Successfully upserted #{successful_count} specialities from #{original_filename}."
    )

    Endpoint.broadcast(@pubsub_topic, "import_finished", %{
      status: :ok,
      message:
        "Successfully imported #{successful_count} specialities from #{original_filename}.",
      count: successful_count,
      topic: @pubsub_topic
    })

    delete_temporary_file_on_final_success(file_path, original_filename)
    :ok
  end

  defp handle_upsert_partial_success(
         successful_count,
         failed_batches_info,
         original_filename,
         file_path
       ) do
    error_summary =
      Enum.map_join(failed_batches_info, "; ", fn {batch_num, reason} ->
        "Batch #{batch_num}: #{inspect(reason)}"
      end)

    message =
      "Import for #{original_filename} partially completed. #{successful_count} specialities imported. Errors in batches: #{error_summary}"

    Logger.warning("Oban Worker: #{message}")

    Endpoint.broadcast(@pubsub_topic, "import_finished", %{
      status: :warning,
      message: message,
      count: successful_count,
      errors: failed_batches_info,
      topic: @pubsub_topic
    })

    delete_temporary_file_on_final_success(file_path, original_filename)
    :ok
  end

  defp handle_file_missing_error(original_filename, attempt, max_attempts) do
    error_message = "Import failed for #{original_filename}: Source file missing."
    Logger.warning("Oban Worker (Attempt #{attempt}/#{max_attempts}): #{error_message}")

    if attempt == max_attempts do
      Endpoint.broadcast(@pubsub_topic, "import_finished", %{
        status: :error,
        message: error_message,
        topic: @pubsub_topic
      })
    end

    {:error, error_message}
  end

  defp handle_processing_error(reason_term, original_filename, attempt, max_attempts) do
    reason_string =
      if is_binary(reason_term),
        do: reason_term,
        else: "Processing failed: #{inspect(reason_term)}"

    error_message =
      "Error during import of #{original_filename} (Attempt #{attempt}): #{reason_string}"

    Logger.warning("Oban Worker: #{error_message}")

    if attempt == max_attempts do
      Endpoint.broadcast(@pubsub_topic, "import_finished", %{
        status: :error,
        message: error_message,
        topic: @pubsub_topic
      })
    end

    :ok
  end

  defp delete_temporary_file_on_final_success(file_path, original_filename) do
    case File.rm(file_path) do
      :ok ->
        Logger.info(
          "Oban Worker: Successfully deleted temporary file #{file_path} for #{original_filename}."
        )

      {:error, reason} ->
        Logger.warning(
          "Oban Worker: Failed to delete temporary file #{file_path} for #{original_filename}. Reason: #{inspect(reason)}"
        )
    end
  end
end
