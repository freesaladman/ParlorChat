defmodule ParlorChatWeb.SettingsController do
  use ParlorChatWeb, :controller

  alias ParlorChat.Settings

  action_fallback ParlorChatWeb.FallbackController

  def show(conn, _params), do: render_settings(conn, Settings.get())

  def update(conn, params) do
    with {:ok, settings} <- Settings.update(params, conn.assigns.current_session),
         do: render_settings(conn, settings)
  end

  defp render_settings(conn, settings),
    do: json(conn, %{settings: %{mfa_required: settings.mfa_required}})
end
