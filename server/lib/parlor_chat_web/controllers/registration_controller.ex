defmodule ParlorChatWeb.RegistrationController do
  use ParlorChatWeb, :controller

  alias ParlorChat.Auth.Password
  alias ParlorChatWeb.UserJSON

  action_fallback ParlorChatWeb.FallbackController

  def create(conn, params) do
    with {:ok, id} <- Password.register(params) do
      conn |> put_status(202) |> json(%{registration_id: id})
    end
  end

  def confirm(conn, %{"registration_id" => id, "code" => code})
      when is_binary(id) and is_binary(code) do
    with {:ok, user} <- Password.confirm_registration(id, code) do
      conn |> put_status(201) |> json(%{user: UserJSON.user(user)})
    end
  end

  def confirm(_conn, _params), do: {:error, :invalid_request}
end
