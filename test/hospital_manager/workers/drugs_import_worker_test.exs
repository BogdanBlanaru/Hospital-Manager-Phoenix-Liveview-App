defmodule HospitalManager.Workers.DrugsImportWorkerTest do
  use HospitalManager.DataCase, async: false

  import Oban.Testing, only: [perform_job: 2]

  alias HospitalManager.DrugsNomenclature
  alias HospitalManager.Parsers.DrugsParser
  alias HospitalManager.Workers.DrugsImportWorker
  alias HospitalManagerWeb.Endpoint

  @file_path "path/does/not/matter.xml"
  @original_filename "drugs.xml"
  @pubsub_topic "oban_import_status"

  defp new_job(args) do
    # This helper remains the same.
    worker_string = DrugsImportWorker |> Module.split() |> Enum.join(".")
    now = DateTime.utc_now()

    struct(Oban.Job, %{
      worker: worker_string,
      args: args,
      attempt: 1,
      max_attempts: 3,
      scheduled_at: now,
      attempted_at: now
    })
  end

  setup do
    :ok = :meck.new(File, [:passthrough])
    :ok = :meck.new(DrugsParser, [:passthrough])
    :ok = :meck.new(DrugsNomenclature, [:passthrough])
    :ok = :meck.new(Endpoint, [:passthrough])

    Endpoint.subscribe(@pubsub_topic)

    teardown = fn ->
      :meck.unload(File)
      :meck.unload(DrugsParser)
      :meck.unload(DrugsNomenclature)
      :meck.unload(Endpoint)
    end

    {:ok, teardown: teardown}
  end

  describe "perform/1" do
    @tag :capture_log
    test "when import is fully successful", %{teardown: teardown} do
      job = new_job(%{"file_path" => @file_path, "original_filename" => @original_filename})
      drug_data = [%{code: "D001"}]
      file_path = @file_path

      :meck.expect(File, :exists?, fn ^file_path -> true end)
      :meck.expect(File, :read, fn ^file_path -> {:ok, "<xml>...</xml>"} end)
      :meck.expect(File, :rm, fn ^file_path -> :ok end)

      :meck.expect(DrugsParser, :parse, fn "<xml>...</xml>" ->
        {:ok, drug_data}
      end)

      :meck.expect(DrugsNomenclature, :upsert_drugs, fn ^drug_data -> {:ok, 1, []} end)
      :meck.expect(Endpoint, :broadcast, fn _topic, _event, _payload -> :ok end)

      assert :ok = perform_job(job, [])
      assert :meck.validate(File)
      assert :meck.validate(DrugsParser)
      assert :meck.validate(DrugsNomenclature)
    after
      teardown.()
    end

    @tag :capture_log
    test "when the source file is missing", %{teardown: teardown} do
      job = new_job(%{"file_path" => @file_path, "original_filename" => @original_filename})
      final_attempt_job = %{job | attempt: job.max_attempts}
      file_path = @file_path

      :meck.expect(File, :exists?, fn ^file_path -> false end)

      :meck.expect(Endpoint, :broadcast, fn _topic, _event, payload ->
        assert payload.status == :error
        :ok
      end)

      assert {:error, _} = perform_job(final_attempt_job, [])
      assert :meck.validate(File)
    after
      teardown.()
    end

    @tag :capture_log
    test "when parsing the XML returns no drugs", %{teardown: teardown} do
      job = new_job(%{"file_path" => @file_path, "original_filename" => @original_filename})

      :meck.expect(File, :exists?, fn _ -> true end)
      :meck.expect(File, :read, fn _ -> {:ok, "<xml></xml>"} end)
      :meck.expect(File, :rm, fn _ -> :ok end)
      :meck.expect(DrugsParser, :parse, fn _ -> {:ok, []} end)

      :meck.expect(Endpoint, :broadcast, fn _topic, _event, payload ->
        assert payload.status == :warning
        :ok
      end)

      assert :ok = perform_job(job, [])
      assert :meck.validate(File)
      assert :meck.validate(DrugsParser)
    after
      teardown.()
    end
  end
end
