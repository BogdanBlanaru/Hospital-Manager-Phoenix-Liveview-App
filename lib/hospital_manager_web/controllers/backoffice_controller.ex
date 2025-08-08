defmodule HospitalManagerWeb.BackofficeController do
  use HospitalManagerWeb, :controller

  import Phoenix.LiveView.Controller

  def index(conn, _params) do
    live_render(conn, HospitalManagerWeb.Live.BackofficeLive.Index)
  end
end
