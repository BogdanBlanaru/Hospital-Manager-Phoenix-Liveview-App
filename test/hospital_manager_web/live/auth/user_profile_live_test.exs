defmodule HospitalManagerWeb.Auth.UserProfileLiveTest do
  use HospitalManagerWeb.ConnCase, async: true

  import Phoenix.LiveViewTest
  import HospitalManager.AccountsFixtures
  alias HospitalManager.Accounts

  defp stringify_keys(map) do
    Enum.into(map, %{}, fn {k, v} -> {Atom.to_string(k), v} end)
  end

  describe "Profile page" do
    test "renders profile page", %{conn: conn} do
      user = user_fixture()

      {:ok, _lv, html} =
        conn
        |> log_in_user(user)
        |> live(~p"/auth/users/profile")

      assert html =~ "Profile"
      assert html =~ "Manage your personal details"
    end

    test "redirects if user is not logged in", %{conn: conn} do
      assert {:error, redirect} = live(conn, ~p"/auth/users/profile")
      assert {:redirect, %{to: path, flash: flash}} = redirect
      assert path == ~p"/auth/users/log_in"
      assert %{"error" => "You must log in to access this page."} = flash
    end
  end

  describe "update profile form" do
    setup %{conn: conn} do
      user = user_fixture()
      %{conn: log_in_user(conn, user), user: user}
    end

    test "updates the user's profile with valid data", %{conn: conn, user: user} do
      attrs =
        valid_profile_attributes(%{
          first_name: "Alice",
          last_name: "Wonderland"
          # postal_code: "123456"
        })
        |> stringify_keys()

      {:ok, lv, _html} = live(conn, ~p"/auth/users/profile")

      result =
        lv
        |> form("#profile_form", %{"user" => attrs})
        |> render_submit()

      assert {:error, {:redirect, %{flash: flash, to: to, status: 302}}} = result
      assert to == ~p"/"
      assert byte_size(flash) > 0

      updated_user = Accounts.get_user!(user.id)
      assert updated_user.first_name == "Alice"
      # assert updated_user.city == "Brasov"
    end
  end

  #   test "renders errors with invalid data", %{conn: conn} do
  #     attrs =
  #       valid_profile_attributes(%{
  #         first_name: "",
  #         #phone: "invalid",
  #         #postal_code: "123"
  #       })
  #       |> stringify_keys()

  #     {:ok, lv, _html} = live(conn, ~p"/auth/users/profile")

  #     result =
  #       lv
  #       |> form("#profile_form", %{"user" => attrs})
  #       |> render_submit()

  #     assert result =~ "Profile"
  #     assert result =~ "can't be blank" or result =~ "invalid"
  #   end
  # end
end
