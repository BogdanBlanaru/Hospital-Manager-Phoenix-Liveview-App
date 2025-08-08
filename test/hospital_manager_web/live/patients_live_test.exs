defmodule HospitalManagerWeb.Live.PatientLiveTest do
  use HospitalManagerWeb.ConnCase, async: true

  alias HospitalManager.Accounts

  @strong_password "ValidPass123!"

  setup %{conn: conn} do
    {:ok, _auth_user} =
      Accounts.register_user(%{
        "email" => "admin@example.com",
        "password" => @strong_password,
        "first_name" => "Admin",
        "last_name" => "User",
        "role" => "admin",
        "status" => "active"
      })

    Cachex.clear!(:insurance_houses_cache)
    Cachex.put!(:insurance_houses_cache, :all, [1, 2], ttl: :timer.hours(1))

    {:ok, conn: conn, insurance_houses: [1, 2]}
  end

  describe "mount/edit when editing an existing patient" do
    setup %{conn: conn, insurance_houses: [1, 2]} do
      {:ok, user} =
        Accounts.register_user(%{
          "email" => "editme@example.com",
          "password" => @strong_password,
          "first_name" => "Edit",
          "last_name" => "Me",
          "role" => "patient",
          "status" => "active"
        })

      {:ok, patient} =
        HospitalManager.Patients.create_patient(%{
          "pid" => "9876543210987",
          "birth_date" => ~D[1985-05-05],
          "county" => "Cluj",
          "city" => "Turda",
          "address" => "Str. Libertății 2",
          "phone" => "0723456789",
          "gender" => "M",
          "ci_series" => "CD",
          "ci_number" => "654321",
          "cid" => "1234567890",
          "insurance_house_id" => 2,
          "user_id" => user.id
        })

      {:ok, conn: conn, patient: patient, user: user, insurance_houses: [1, 2]}
    end
  end
end
