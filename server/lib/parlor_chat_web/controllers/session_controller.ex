defmodule ParlorChatWeb.SessionController do
  use ParlorChatWeb, :controller

  alias ParlorChat.Accounts.Sessions
  alias ParlorChat.Auth.{Login, Password}
  alias ParlorChatWeb.UserJSON

  action_fallback ParlorChatWeb.FallbackController

  def create(conn, %{"email" => email, "password" => password})
      when is_binary(email) and is_binary(password) do
    with {:ok, user} <- Password.authenticate(email, password) do
      case Login.start(user) do
        {:ok, token} ->
          created(conn, user, token)

        {:mfa, method, mfa_token} ->
          json(conn, %{mfa_required: true, method: method, mfa_token: mfa_token})

        error ->
          error
      end
    end
  end

  def create(_conn, _params), do: {:error, :invalid_request}

  def complete_mfa(conn, %{"mfa_token" => mfa_token, "code" => code})
      when is_binary(mfa_token) and is_binary(code) do
    with {:ok, user, token} <- Login.complete(mfa_token, code), do: created(conn, user, token)
  end

  def complete_mfa(_conn, _params), do: {:error, :invalid_request}

  def delete(conn, _params) do
    Sessions.revoke(conn.assigns.current_session)
    send_resp(conn, 204, "")
  end

  defp created(conn, user, token),
    do: conn |> put_status(201) |> json(%{token: token, user: UserJSON.user(user)})
end
