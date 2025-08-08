defmodule HospitalManagerWeb.ErrorHTMLTest do
  use HospitalManagerWeb.ConnCase, async: true
  import Phoenix.Template

  test "renders 404.html" do
    conn = build_conn()
    rendered_html = render_to_string(HospitalManagerWeb.ErrorHTML, "404", "html", conn: conn)
    assert rendered_html =~ "Record Not Found"
    assert rendered_html =~ "404"
  end

  test "renders 500.html" do
    conn = build_conn()
    rendered_html = render_to_string(HospitalManagerWeb.ErrorHTML, "500", "html", conn: conn)
    assert rendered_html =~ "System Emergency"
    assert rendered_html =~ "500"
  end
end
