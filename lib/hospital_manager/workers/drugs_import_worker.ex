defmodule HospitalManager.Workers.DrugsImportWorker do
  @moduledoc """
  An Oban worker responsible for importing XML drug data in the background.
  It handles file reading, parsing, data upsertion, and status notifications.
  """
  use Oban.Worker, queue: :xml_import, max_attempts: 3

  alias HospitalManager.DrugsNomenclature
  alias HospitalManager.Parsers.DrugsParser
  alias HospitalManagerWeb.Endpoint
  require Logger

  @pubsub_topic "oban_import_status_drugs"

  @impl Oban.Worker
  def perform(
        %Oban.Job{
          args: %{"file_path" => file_path, "original_filename" => original_filename},
          attempt: attempt,
          max_attempts: job_max_attempts
        } = job
      ) do
    Logger.info(
      "Oban Worker (Attempt #{attempt}/#{job_max_attempts}): Starting XML import for #{original_filename} from path: #{file_path}"
    )

    with true <- File.exists?(file_path) || {:error, :file_missing},
         {:ok, xml_content_string} <- read_xml_file(file_path, original_filename, job),
         {:ok, transformed_drugs} <- DrugsParser.parse(xml_content_string) do
      handle_transformed_drugs(transformed_drugs, original_filename, file_path, job)
    else
      {:error, :file_missing} ->
        handle_file_missing_error(original_filename, job)

      {:error, reason} ->
        handle_processing_error(reason, original_filename, job)
    end
  end

  defp read_xml_file(file_path, original_filename, %Oban.Job{attempt: attempt}) do
    case File.read(file_path) do
      {:ok, content} ->
        {:ok, content}

      {:error, reason} ->
        error_message =
          "Critical error during file read for import of #{original_filename} (Attempt #{attempt}): #{inspect(reason)}"

        {:error, error_message}
    end
  end

  defp handle_transformed_drugs(transformed_drugs, original_filename, file_path, job) do
    if Enum.empty?(transformed_drugs) do
      handle_empty_drugs(original_filename, file_path, job)
    else
      handle_non_empty_drugs(transformed_drugs, original_filename, file_path, job)
    end
  end

  defp handle_empty_drugs(original_filename, file_path, _job) do
    Logger.info("Oban Worker: No drug data found in XML #{original_filename}.")

    Endpoint.broadcast(@pubsub_topic, "import_finished", %{
      status: :warning,
      message: "Import for #{original_filename} completed: No drug data found.",
      count: 0,
      topic: @pubsub_topic
    })

    delete_temporary_file_on_final_success(file_path, original_filename)
    :ok
  end

  defp handle_non_empty_drugs(transformed_drugs, original_filename, file_path, job) do
    Logger.info(
      "Oban Worker: Parsed #{Enum.count(transformed_drugs)} drugs from #{original_filename}. Starting upsert..."
    )

    case DrugsNomenclature.upsert_drugs(transformed_drugs) do
      {:ok, successful_count, []} ->
        handle_upsert_success(successful_count, original_filename, file_path, job)

      {:ok, successful_count, failed_batches_info} ->
        handle_upsert_partial_success(
          successful_count,
          failed_batches_info,
          original_filename,
          file_path,
          job
        )
    end
  end

  defp handle_upsert_success(successful_count, original_filename, file_path, _job) do
    Logger.info(
      "Oban Worker: Successfully upserted #{successful_count} drugs from #{original_filename}."
    )

    Endpoint.broadcast(@pubsub_topic, "import_finished", %{
      status: :ok,
      message: "Successfully imported #{successful_count} drugs from #{original_filename}.",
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
         file_path,
         _job
       ) do
    error_summary =
      Enum.map_join(failed_batches_info, "; ", fn {batch_num, reason} ->
        "Batch #{batch_num}: #{inspect(reason)}"
      end)

    message =
      "Import for #{original_filename} partially completed. #{successful_count} drugs imported. Errors in batches: #{error_summary}"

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

  defp handle_file_missing_error(original_filename, %Oban.Job{
         attempt: attempt,
         max_attempts: max_attempts
       }) do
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

  defp handle_processing_error(reason_term, original_filename, %Oban.Job{
         attempt: attempt,
         max_attempts: max_attempts
       }) do
    reason_string =
      if is_binary(reason_term) do
        reason_term
      else
        "Processing failed: #{inspect(reason_term)}"
      end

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

    {:error, error_message}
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
