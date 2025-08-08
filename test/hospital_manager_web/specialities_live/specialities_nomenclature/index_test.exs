defmodule HospitalManagerWeb.SpecialitiesLive.SpecialitiesNomenclature.IndexTest do
  use HospitalManagerWeb.ConnCase, async: false

  import Phoenix.LiveViewTest
  import HospitalManager.AccountsFixtures
  alias HospitalManagerWeb.Endpoint

  @pubsub_topic "oban_import_status_specialities"

  defp speciality_attrs_fixture(attrs \\ %{}) do
    Map.merge(
      %{
        id: Ecto.UUID.generate(),
        code: ("SPC" <> :crypto.strong_rand_bytes(4)) |> Base.encode16(),
        name: "Test Speciality",
        valid_from: ~D[2024-01-01],
        inserted_by: nil,
        updated_by: nil
      },
      attrs
    )
  end

  defp speciality_db_fixture(attrs) do
    user = HospitalManager.AccountsFixtures.user_fixture()

    {:ok, speciality} =
      speciality_attrs_fixture(attrs)
      |> HospitalManager.SpecialitiesNomenclature.create_speciality(user)

    speciality
  end

  setup do
    user = user_fixture(%{role: "admin"})
    conn = log_in_user(build_conn(), user)

    on_exit(fn ->
      try do
        :meck.unload()
      catch
        :error, {:not_mocked, _} -> :ok
      end
    end)

    :ok = :meck.new(HospitalManager.SpecialitiesNomenclature, [:passthrough])
    :ok = :meck.new(Endpoint, [:passthrough])

    {:ok, conn: conn}
  end

  describe "SpecialitiesLive.Index Rendering and Searching" do
    test "mounts and lists specialities", %{conn: conn} do
      speciality_attrs = speciality_attrs_fixture()

      :meck.expect(HospitalManager.SpecialitiesNomenclature, :list_specialities, 1, fn _ ->
        %Scrivener.Page{
          entries: [speciality_attrs],
          page_number: 1,
          page_size: 15,
          total_entries: 1,
          total_pages: 1
        }
      end)

      {:ok, _view, html} = live(conn, ~p"/backoffice/nomenclature/specialities")
      assert html =~ "Specialities"
      assert html =~ "Test Speciality"
    end

    test "updates the page when an import is finished", %{conn: conn} do
      new_speciality = speciality_attrs_fixture(%{name: "Newly Imported Speciality"})

      :meck.expect(HospitalManager.SpecialitiesNomenclature, :list_specialities, 1, fn _ ->
        %Scrivener.Page{
          entries: [],
          page_number: 1,
          page_size: 15,
          total_entries: 0,
          total_pages: 1
        }
      end)

      {:ok, view, html} = live(conn, ~p"/backoffice/nomenclature/specialities")
      refute html =~ "Newly Imported Speciality"

      :meck.expect(HospitalManager.SpecialitiesNomenclature, :list_specialities, 1, fn _ ->
        %Scrivener.Page{
          entries: [new_speciality],
          page_number: 1,
          page_size: 15,
          total_entries: 1,
          total_pages: 1
        }
      end)

      Endpoint.subscribe(@pubsub_topic)

      Endpoint.broadcast(@pubsub_topic, "import_finished", %{
        status: :ok,
        message: "Import finished!",
        count: 1,
        topic: @pubsub_topic
      })

      assert render(view) =~ "Newly Imported Speciality"
      assert :meck.validate(HospitalManager.SpecialitiesNomenclature)
    end
  end

  describe "Modal and Form Component Interactions" do
    test "opens the edit modal for a speciality", %{conn: conn} do
      speciality = speciality_db_fixture(%{name: "Speciality To Be Edited"})

      {:ok, view, _html} = live(conn, ~p"/backoffice/nomenclature/specialities")

      view
      |> element("#speciality-#{speciality.id} a[title='Edit']")
      |> render_click()

      assert has_element?(view, "#speciality-modal")
      assert render(view) =~ "Edit Speciality"
      assert render(view) =~ "Speciality To Be Edited"
    end

    test "refreshes the list when form component saves", %{conn: conn} do
      :meck.expect(HospitalManager.SpecialitiesNomenclature, :list_specialities, 1, fn _ ->
        %Scrivener.Page{
          entries: [],
          page_number: 1,
          page_size: 15,
          total_entries: 0,
          total_pages: 1
        }
      end)

      {:ok, view, html} = live(conn, ~p"/backoffice/nomenclature/specialities")
      refute html =~ "A Freshly Saved Speciality"

      new_speciality = speciality_attrs_fixture(%{name: "A Freshly Saved Speciality"})

      :meck.expect(HospitalManager.SpecialitiesNomenclature, :list_specialities, 1, fn _ ->
        %Scrivener.Page{
          entries: [new_speciality],
          page_number: 1,
          page_size: 15,
          total_entries: 1,
          total_pages: 1
        }
      end)

      send(
        view.pid,
        {HospitalManagerWeb.Live.Components.ModalFormComponent, {:saved, %{name: "dummy"}}}
      )

      assert render(view) =~ "A Freshly Saved Speciality"
      assert :meck.validate(HospitalManager.SpecialitiesNomenclature)
    end
  end
end
