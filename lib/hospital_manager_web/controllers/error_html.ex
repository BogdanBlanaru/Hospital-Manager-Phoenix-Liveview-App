defmodule HospitalManagerWeb.ErrorHTML do
  @moduledoc """
  Renders custom, themed error pages for the application.
  This module handles common HTTP errors like 403, 404, 500, and 503.
  """
  use HospitalManagerWeb, :html
  use Gettext, backend: HospitalManagerWeb.Gettext

  defp put_locale(assigns) do
    conn = assigns.conn

    default_locale =
      Application.get_env(:hospital_manager, HospitalManagerWeb.Gettext)[:default_locale]

    locale = Map.get(conn.req_cookies, "locale") || default_locale
    Gettext.put_locale(HospitalManagerWeb.Gettext, locale)
  end

  @doc """
  Renders the appropriate error page based on the status code.

  It is responsible for rendering templates for:
    * 403 Forbidden
    * 404 Not Found
    * 500 Internal Server Error
    * 503 Service Unavailable
  """
  def render("403.html", assigns) do
    put_locale(assigns)

    ~H"""
    <!DOCTYPE html>
    <html lang="en" class="h-full">
      <head>
        <meta charset="utf-8" />
        <meta http-equiv="X-UA-Compatible" content="IE=edge" />
        <meta name="viewport" content="width=device-width, initial-scale=1.0" />
        <title>{gettext("Access Denied")}</title>
        <link phx-track-static rel="stylesheet" href={~p"/assets/app.css"} />
      </head>
      <body class="bg-slate-50 dark:bg-slate-900 flex items-center justify-center h-full text-slate-700 dark:text-slate-300">
        <div class="text-center animate-fade-in-up">
          <.icon name="hero-no-symbol-solid" class="mx-auto h-24 w-24 text-amber-500" />

          <h1 class="mt-6 text-2xl md:text-4xl font-bold text-slate-800 dark:text-slate-100 tracking-tight">
            {gettext("Access Denied")}
          </h1>
          <h2 class="mt-2 text-6xl md:text-8xl font-black text-amber-500">403</h2>
          <p class="mt-4 text-slate-500 dark:text-slate-400">
            {gettext("You do not have the necessary permissions to view this page.")}
          </p>
          <div class="mt-8">
            <a
              href={~p"/"}
              class="px-6 py-3 bg-amber-600 text-white font-semibold rounded-lg shadow-md hover:bg-amber-700 transition-all duration-200 transform hover:scale-105"
            >
              {gettext("Return to Dashboard")}
            </a>
          </div>
        </div>
      </body>
    </html>
    """
  end

  def render("404.html", assigns) do
    put_locale(assigns)

    ~H"""
    <!DOCTYPE html>
    <html lang="en" class="h-full">
      <head>
        <meta charset="utf-8" /> <meta http-equiv="X-UA-Compatible" content="IE=edge" />
        <meta name="viewport" content="width=device-width, initial-scale=1.0" />
        <title>{gettext("Record Not Found")}</title>
        <link phx-track-static rel="stylesheet" href={~p"/assets/app.css"} />
        <style>
          .icon-pulse {
            animation: pulse-subtle 2.5s cubic-bezier(0.4, 0, 0.6, 1) infinite;
          }
          @keyframes pulse-subtle {
            0%, 100% {
              opacity: 1;
              transform: scale(1);
            }
            50% {
              opacity: 0.7;
              transform: scale(1.05);
            }
          }
        </style>
      </head>

      <body class="bg-slate-50 dark:bg-slate-900 flex items-center justify-center h-full text-slate-700 dark:text-slate-300">
        <div class="text-center animate-fade-in-up">
          <.icon name="hero-document-text" class="mx-auto h-24 w-24 text-sky-500/80 icon-pulse" />
          <h1 class="mt-6 text-2xl md:text-4xl font-bold text-slate-800 dark:text-slate-100 tracking-tight">
            {gettext("Record Not Found")}
          </h1>

          <h2 class="mt-2 text-6xl md:text-8xl font-black text-sky-500">404</h2>

          <p class="mt-4 text-slate-500 dark:text-slate-400">
            {gettext("The specific resource or page you requested does not exist in our system.")}
          </p>

          <div class="mt-8">
            <a
              href={~p"/"}
              class="px-6 py-3 bg-sky-600 text-white font-semibold rounded-lg shadow-md hover:bg-sky-700 transition-all duration-200 transform hover:scale-105"
            >
              {gettext("Return to Dashboard")}
            </a>
          </div>
        </div>
      </body>
    </html>
    """
  end

  def render("500.html", assigns) do
    put_locale(assigns)

    ~H"""
    <!DOCTYPE html>
    <html lang="en" class="h-full">
      <head>
        <meta charset="utf-8" /> <meta http-equiv="X-UA-Compatible" content="IE=edge" />
        <meta name="viewport" content="width=device-width, initial-scale=1.0" />
        <title>{gettext("System Unavailable")}</title>
        <link phx-track-static rel="stylesheet" href={~p"/assets/app.css"} />
        <style>
          .ekg-path {
            stroke-dasharray: 1000;
            stroke-dashoffset: 1000;
            animation: draw-ekg 3s linear forwards;
          }
          @keyframes draw-ekg {
            to {
              stroke-dashoffset: 0;
            }
          }
        </style>
      </head>

      <body class="bg-slate-50 dark:bg-slate-900 flex items-center justify-center h-full text-slate-700 dark:text-slate-300">
        <div class="text-center animate-fade-in-up">
          <div class="w-64 h-24 mx-auto">
            <svg viewBox="0 0 200 60" xmlns="http://www.w3.org/2000/svg">
              <path
                class="ekg-path"
                d="M0 30 L40 30 L45 20 L55 40 L60 30 L70 30 L75 10 L80 50 L85 30 L160 30 L162 30"
                fill="none"
                stroke="#ef4444"
                stroke-width="1.5"
              />
              <line
                x1="160"
                y1="30"
                x2="200"
                y2="30"
                stroke="#ef4444"
                stroke-width="1.5"
                class="opacity-50"
              />
            </svg>
          </div>

          <h1 class="mt-6 text-2xl md:text-4xl font-bold text-slate-800 dark:text-slate-100 tracking-tight">
            {gettext("System Emergency")}
          </h1>

          <h2 class="mt-2 text-6xl md:text-8xl font-black text-red-500">500</h2>

          <p class="mt-4 text-slate-500 dark:text-slate-400">
            {gettext("A critical error occurred on our server. Our technical team has been notified.")}
          </p>

          <div class="mt-8">
            <a
              href={~p"/"}
              class="px-6 py-3 bg-red-600 text-white font-semibold rounded-lg shadow-md hover:bg-red-700 transition-all duration-200 transform hover:scale-105"
            >
              {gettext("Attempt to Return Home")}
            </a>
          </div>
        </div>
      </body>
    </html>
    """
  end

  def render("503.html", assigns) do
    put_locale(assigns)

    ~H"""
    <!DOCTYPE html>
    <html lang="en" class="h-full">
      <head>
        <meta charset="utf-8" />
        <meta http-equiv="X-UA-Compatible" content="IE=edge" />
        <meta name="viewport" content="width=device-width, initial-scale=1.0" />
        <title>{gettext("Temporarily Unavailable")}</title>
        <link phx-track-static rel="stylesheet" href={~p"/assets/app.css"} />
      </head>
      <body class="bg-slate-50 dark:bg-slate-900 flex items-center justify-center h-full text-slate-700 dark:text-slate-300">
        <div class="text-center animate-fade-in-up">
          <.icon name="hero-cog-6-tooth-solid" class="mx-auto h-24 w-24 text-gray-400 animate-spin" />

          <h1 class="mt-6 text-2xl md:text-4xl font-bold text-slate-800 dark:text-slate-100 tracking-tight">
            {gettext("Temporarily Unavailable")}
          </h1>
          <h2 class="mt-2 text-6xl md:text-8xl font-black text-gray-500">503</h2>
          <p class="mt-4 text-slate-500 dark:text-slate-400">
            {gettext("We're performing scheduled maintenance. Please check back soon.")}
          </p>
        </div>
      </body>
    </html>
    """
  end
end
