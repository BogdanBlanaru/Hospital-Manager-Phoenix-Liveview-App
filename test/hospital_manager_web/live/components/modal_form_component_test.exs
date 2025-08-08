defmodule HospitalManagerWeb.Live.Components.ModalFormComponentTest do
  use HospitalManagerWeb.ConnCase, async: false

  import Phoenix.LiveViewTest
  import HospitalManager.AccountsFixtures

  alias HospitalManager.DrugsNomenclature
  alias HospitalManager.Nomenclatures.Drug

  setup do
    user = user_fixture(%{role: "admin"})
    conn = log_in_user(build_conn(), user)
    :ok = :meck.new(DrugsNomenclature, [:passthrough])
    teardown = fn -> :meck.unload(DrugsNomenclature) end
    {:ok, conn: conn, teardown: teardown}
  end

  describe "FormComponent interactions" do
    test "shows validation errors when creating a new item fails", %{
      conn: conn,
      teardown: teardown
    } do
      {:ok, view, _html} = live(conn, ~p"/backoffice/nomenclature/drugs")
      view |> element("a", "Add drug") |> render_click()

      assert has_element?(view, "#drug-form-new")

      :meck.expect(DrugsNomenclature, :create_drug, fn _params ->
        {:error, Drug.changeset(%Drug{}, %{code: ""})}
      end)

      form = element(view, "#drug-form-new")
      render_submit(form)

      assert has_element?(view, "#drug-form-new")
    after
      teardown.()
    end
  end
end
