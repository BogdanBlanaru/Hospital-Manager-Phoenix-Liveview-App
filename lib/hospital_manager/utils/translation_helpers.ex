defmodule HospitalManager.Utils.TranslationHelpers do
  @moduledoc """
  Provides helper functions for translating user role and status values.
  These functions map raw values (from constants or the database) to
  localized strings using Gettext.
  """

  use Gettext, backend: HospitalManagerWeb.Gettext

  def translate_user_role("sysadmin"), do: gettext("role.sysadmin")
  def translate_user_role("admin"), do: gettext("role.admin")
  def translate_user_role("doctor"), do: gettext("role.doctor")
  def translate_user_role("patient"), do: gettext("role.patient")
  def translate_user_role(role), do: role

  def translate_user_status("active"), do: gettext("status.active")
  def translate_user_status("inactive"), do: gettext("status.inactive")
  def translate_user_status("locked"), do: gettext("status.locked")
  def translate_user_status("deleted"), do: gettext("status.deleted")
  def translate_user_status(status), do: status
end
