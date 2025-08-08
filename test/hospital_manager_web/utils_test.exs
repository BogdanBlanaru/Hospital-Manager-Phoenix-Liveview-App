defmodule HospitalManagerWeb.UtilsTest do
  use HospitalManagerWeb.ConnCase, async: true

  alias HospitalManagerWeb.Utils

  test "sign_id/1 signs a valid ID" do
    id = 123
    signed_token = Utils.sign_id(id)
    assert is_binary(signed_token)
    refute signed_token == ""
  end

  test "sign_id/1 returns nil for a nil ID" do
    assert Utils.sign_id(nil) == nil
  end

  test "verify_id/1 verifies a valid token" do
    id = 456
    signed_token = Utils.sign_id(id)
    assert Utils.verify_id(signed_token) == {:ok, id}
  end

  test "verify_id/1 returns error for an invalid token" do
    invalid_token = "some_invalid_token"
    assert Utils.verify_id(invalid_token) == {:error, :invalid_token}
  end

  test "verify_id/1 returns error for a non-binary input" do
    assert Utils.verify_id(123) == {:error, :invalid_token}
    assert Utils.verify_id(nil) == {:error, :invalid_token}
  end

  test "signed and then verified ID matches original" do
    id = 789
    signed_token = Utils.sign_id(id)
    assert {:ok, ^id} = Utils.verify_id(signed_token)
  end
end
