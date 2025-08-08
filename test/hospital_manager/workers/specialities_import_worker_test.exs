defmodule HospitalManager.Workers.SpecialitiesImportWorkerTest do
  use ExUnit.Case
  import ExUnit.CaptureLog

  alias HospitalManager.SpecialitiesNomenclature
  alias HospitalManager.Workers.SpecialitiesImportWorker

  @valid_xml """
  <Root>
    <Speciality code=\"01\" name=\"Cardiology\" validFrom=\"2024-01-01\"/>
    <Speciality code=\"02\" name=\"Neurology\" validFrom=\"2024-02-01\"/>
  </Root>
  """

  setup do
    :ok = :meck.new(SpecialitiesNomenclature, [:passthrough])
    teardown = fn -> :meck.unload(SpecialitiesNomenclature) end
    {:ok, teardown: teardown}
  end

  test "perform/1 imports specialities and broadcasts success", %{teardown: teardown} do
    path = Path.join([System.tmp_dir!(), "test_specialities.xml"])
    File.write!(path, @valid_xml)
    assert File.exists?(path)

    job = %Oban.Job{
      args: %{"file_path" => path, "original_filename" => "test_specialities.xml"},
      attempt: 1,
      max_attempts: 1
    }

    :meck.expect(SpecialitiesNomenclature, :upsert_specialities, 1, fn list ->
      assert length(list) == 2
      {:ok, 2, []}
    end)

    assert :ok = SpecialitiesImportWorker.perform(job)
    teardown.()
  end

  test "perform/1 handles missing file", %{teardown: teardown} do
    capture_log(fn ->
      job = %Oban.Job{
        args: %{"file_path" => "/tmp/nonexistent.xml", "original_filename" => "nonexistent.xml"},
        attempt: 1,
        max_attempts: 1
      }

      assert {:error, _} = SpecialitiesImportWorker.perform(job)
    end)

    teardown.()
  end

  test "perform/1 handles parse error", %{teardown: teardown} do
    path = Path.join([System.tmp_dir!(), "bad_specialities.xml"])
    File.write!(path, "<Root><Speciality></Root>")

    job = %Oban.Job{
      args: %{"file_path" => path, "original_filename" => "bad_specialities.xml"},
      attempt: 1,
      max_attempts: 1
    }

    log =
      capture_log(fn ->
        assert :ok = SpecialitiesImportWorker.perform(job)
      end)

    assert log =~ "fatal"
    File.rm!(path)
    teardown.()
  end
end
