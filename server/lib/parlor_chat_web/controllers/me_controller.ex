defmodule ParlorChatWeb.MeController do
  use ParlorChatWeb, :controller

  alias ParlorChat.Accounts.Sessions
  alias ParlorChat.Auth.{Password, Totp}
  alias ParlorChatWeb.UserJSON

  action_fallback ParlorChatWeb.FallbackController

  def show(conn, _params) do
    user = conn.assigns.current_user
    json(conn, %{user: user |> UserJSON.user() |> Map.put(:totp_enabled, Totp.enabled?(user))})
  end

  def start_totp(conn, %{"password" => password}) when is_binary(password) do
    user = conn.assigns.current_user

    with :ok <- Password.confirm(user, password),
         {:ok, setup} <- Totp.start_setup(user) do
      json(conn, setup)
    end
  end

  def start_totp(_conn, _params), do: {:error, :invalid_request}

  def confirm_totp(conn, %{"code" => code}) when is_binary(code) do
    with {:ok, recovery_codes} <- Totp.confirm_setup(conn.assigns.current_user, code) do
      Sessions.mark_mfa(conn.assigns.current_session)
      json(conn, %{recovery_codes: recovery_codes})
    end
  end

  def confirm_totp(_conn, _params), do: {:error, :invalid_request}

  def disable_totp(conn, %{"password" => password, "code" => code})
      when is_binary(password) and is_binary(code) do
    user = conn.assigns.current_user

    with :ok <- Password.confirm(user, password),
         {:ok, :disabled} <- Totp.disable(user, code) do
      send_resp(conn, 204, "")
    end
  end

  def disable_totp(_conn, _params), do: {:error, :invalid_request}
end
