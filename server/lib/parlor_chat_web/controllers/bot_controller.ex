defmodule ParlorChatWeb.BotController do
  use ParlorChatWeb, :controller

  alias ParlorChat.Accounts.Bots

  action_fallback ParlorChatWeb.FallbackController

  def index(conn, _params), do: json(conn, %{bots: Enum.map(Bots.list(), &bot/1)})

  def create(conn, params) do
    with {:ok, {user, token}} <- Bots.create(params) do
      conn |> put_status(201) |> json(%{bot: bot(user), token: token})
    end
  end

  def replace_token(conn, %{"id" => id}) do
    with {:ok, token} <- Bots.replace_token(id), do: json(conn, %{token: token})
  end

  def delete(conn, %{"id" => id}) do
    with :ok <- Bots.delete(id), do: send_resp(conn, 204, "")
  end

  defp bot(user), do: %{id: user.id, username: user.username, created_at: user.inserted_at}
end
