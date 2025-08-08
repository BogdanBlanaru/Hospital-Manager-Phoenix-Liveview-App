defmodule HospitalManagerWeb.PageControllerTest do
  use HospitalManagerWeb.ConnCase

  test "GET /", %{conn: conn} do
    conn = get(conn, ~p"/")
    assert html_response(conn, 200) =~ "Hospital"
  end
end
