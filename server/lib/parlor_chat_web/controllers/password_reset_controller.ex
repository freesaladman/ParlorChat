defmodule ParlorChatWeb.PasswordResetController do
  use ParlorChatWeb, :controller

  alias ParlorChat.Auth.Password

  action_fallback ParlorChatWeb.FallbackController

  def create(conn, %{"email" => email}) when is_binary(email) do
    with {:ok, id} <- Password.request_reset(email) do
      conn |> put_status(202) |> json(%{reset_id: id})
    end
  end

  def create(_conn, _params), do: {:error, :invalid_request}

  def confirm(conn, %{"reset_id" => id, "code" => code, "password" => password})
      when is_binary(id) and is_binary(code) and is_binary(password) do
    with {:ok, :reset} <- Password.reset(id, code, password), do: send_resp(conn, 204, "")
  end

  def confirm(_conn, _params), do: {:error, :invalid_request}
end
