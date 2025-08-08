defmodule HospitalManagerWeb.Router do
  use HospitalManagerWeb, :router

  import HospitalManagerWeb.Auth.UserAuth

  pipeline :browser do
    plug :accepts, ["html"]
    plug :fetch_session
    plug :fetch_live_flash
    plug :put_root_layout, html: {HospitalManagerWeb.Layouts, :root}
    plug :protect_from_forgery
    plug :put_secure_browser_headers
    plug :fetch_current_user

    plug HospitalManagerWeb.Plugs.Locale
  end

  pipeline :api do
    plug :accepts, ["json"]
  end

  scope "/", HospitalManagerWeb do
    pipe_through :browser

    get "/", PageController, :home

    get "/locale/:locale", LocaleController, :switch
  end

  # Other scopes may use custom stacks.
  # scope "/api", HospitalManagerWeb do
  #   pipe_through :api
  # end

  # Enable LiveDashboard and Swoosh mailbox preview in development
  if Application.compile_env(:hospital_manager, :dev_routes) do
    # If you want to use the LiveDashboard in production, you should put
    # it behind authentication and allow only admins to access it.
    # If your application does not have an admins-only section yet,
    # you can use Plug.BasicAuth to set up some basic authentication
    # as long as you are also using SSL (which you should anyway).
    import Phoenix.LiveDashboard.Router

    scope "/dev" do
      pipe_through :browser

      live_dashboard "/dashboard", metrics: HospitalManagerWeb.Telemetry
      forward "/mailbox", Plug.Swoosh.MailboxPreview
    end
  end

  ## Authentication routes

  scope "/auth", HospitalManagerWeb.Auth, as: :auth do
    pipe_through [:browser, :redirect_if_user_is_authenticated]

    live_session :redirect_if_user_is_authenticated,
      on_mount: [{HospitalManagerWeb.Auth.UserAuth, :redirect_if_user_is_authenticated}] do
      live "/users/register", UserRegistrationLive, :new
      live "/users/log_in", UserLoginLive, :new
      live "/users/reset_password", UserForgotPasswordLive, :new
      live "/users/reset_password/:token", UserResetPasswordLive, :edit
    end

    post "/users/log_in", UserSessionController, :create
  end

  scope "/auth", HospitalManagerWeb.Auth, as: :auth do
    pipe_through [:browser, :require_authenticated_user]

    live_session :require_authenticated_user,
      on_mount: [{HospitalManagerWeb.Auth.UserAuth, :ensure_authenticated}] do
      live "/users/settings", UserSettingsLive, :edit
      live "/users/settings/confirm_email/:token", UserSettingsLive, :confirm_email

      live "/users/profile", UserProfileLive, :edit
    end
  end

  scope "/auth", HospitalManagerWeb.Auth, as: :auth do
    pipe_through [:browser]

    delete "/users/log_out", UserSessionController, :delete

    live_session :current_user,
      on_mount: [{HospitalManagerWeb.Auth.UserAuth, :mount_current_user}] do
      live "/users/confirm/:token", UserConfirmationLive, :edit
      live "/users/confirm", UserConfirmationInstructionsLive, :new
    end
  end

  scope "/backoffice", as: :backoffice do
    pipe_through [:browser, :require_authenticated_user, :ensure_admin]

    live_session :backoffice_authenticated,
      on_mount: [{HospitalManagerWeb.Auth.UserAuth, :ensure_authenticated}] do
      live "/", HospitalManagerWeb.Live.BackofficeLive.Index, :index
      live "/nomenclature/drugs", HospitalManagerWeb.DrugsLive.DrugsNomenclature.Index, :index

      live "/nomenclature/specialities",
           HospitalManagerWeb.SpecialitiesLive.SpecialitiesNomenclature.Index,
           :index

      live "/nomenclature/doctors",
           HospitalManagerWeb.MedicalDoctorsLive.MedicalDoctorsNomenclature.Index,
           :index

      live "/nomenclature/laboratory-services",
           HospitalManagerWeb.Live.LaboratoryService.Index,
           :index

      live "/nomenclature/diagnoses",
           HospitalManagerWeb.DiagnosesLive.DiagnosesNomenclature.Index,
           :index

      live "/patients",
           HospitalManagerWeb.Live.Patient.Index,
           :index

      live "/departments",
           HospitalManagerWeb.DepartmentsLive.Index,
           :index

      live "/contract-types",
           HospitalManagerWeb.Live.Contracts.ContractTypes.Index,
           :index

      live "/contracts",
           HospitalManagerWeb.Live.Contracts.ContractsLive.Index,
           :index

      live "/contracts-lab-services",
           HospitalManagerWeb.Live.Contracts.ContractsLaboratoryServicesLive.Index

      :index

      live "/suppliers",
           HospitalManagerWeb.Live.Contracts.SupplierLive.Index,
           :index

      live "/doctors", HospitalManagerWeb.DoctorsLive.Index, :index

      live "/hospitalisations", HospitalManagerWeb.HospitalisationLive.Index, :index
      live "/hospitalisations/:id", HospitalManagerWeb.HospitalisationLive.Show, :show

      live "/admin/sequences",
           HospitalManagerWeb.SequencesLive.Index,
           :index
    end

    scope "/pharmacy", HospitalManagerWeb.Live, as: :pharmacy do
      live "/inventory", PharmacyInventoryLive.Index, :index
    end
  end
end
