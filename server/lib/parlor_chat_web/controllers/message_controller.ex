defmodule ParlorChatWeb.MessageController do
  use ParlorChatWeb, :controller

  alias ParlorChat.Messages
  alias ParlorChatWeb.ChannelJSON

  action_fallback ParlorChatWeb.FallbackController

  def index(conn, %{"channel_id" => channel_id}) do
    with {:ok, page} <-
           Messages.list(conn.assigns.current_user, channel_id, conn.query_params) do
      json(conn, %{page | messages: Enum.map(page.messages, &ChannelJSON.message/1)})
    end
  end

  def create(conn, %{"channel_id" => channel_id}) do
    with {:ok, message} <-
           Messages.create(conn.assigns.current_user, channel_id, conn.body_params),
         do: conn |> put_status(201) |> json(%{message: ChannelJSON.message(message)})
  end

  def update(conn, %{"channel_id" => channel_id, "id" => id}) do
    with {:ok, message} <-
           Messages.update(conn.assigns.current_user, channel_id, id, conn.body_params),
         do: json(conn, %{message: ChannelJSON.message(message)})
  end

  def delete(conn, %{"channel_id" => channel_id, "id" => id}) do
    with :ok <- Messages.delete(conn.assigns.current_user, channel_id, id),
         do: send_resp(conn, 204, "")
  end
end
