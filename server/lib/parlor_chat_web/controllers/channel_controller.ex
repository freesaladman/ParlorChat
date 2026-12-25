defmodule ParlorChatWeb.ChannelController do
  use ParlorChatWeb, :controller

  alias ParlorChat.Channels
  alias ParlorChatWeb.{ChannelJSON, UserJSON}

  action_fallback ParlorChatWeb.FallbackController

  def index(conn, _params) do
    channels = Channels.list(conn.assigns.current_user)
    json(conn, %{channels: Enum.map(channels, &ChannelJSON.channel/1)})
  end

  def create(conn, params) do
    with {:ok, channel} <- Channels.create(conn.assigns.current_user, params),
         do: conn |> put_status(201) |> json(%{channel: ChannelJSON.channel(channel)})
  end

  def update(conn, %{"id" => id}) do
    # Body only: `id` here is the one in the path.
    with {:ok, channel} <- Channels.update(conn.assigns.current_user, id, conn.body_params),
         do: json(conn, %{channel: ChannelJSON.channel(channel)})
  end

  def delete(conn, %{"id" => id}),
    do: no_content(conn, Channels.delete(conn.assigns.current_user, id))

  def access(conn, %{"id" => id}) do
    with {:ok, %{users: users, groups: groups}} <- Channels.access(conn.assigns.current_user, id) do
      groups =
        Enum.map(groups, fn group ->
          %{id: group.id, name: group.name, members: Enum.map(group.members, &UserJSON.public/1)}
        end)

      json(conn, %{users: Enum.map(users, &UserJSON.public/1), groups: groups})
    end
  end

  def add_user(conn, %{"id" => id, "user_id" => user_id}),
    do: no_content(conn, Channels.add_user(conn.assigns.current_user, id, user_id))

  def remove_user(conn, %{"id" => id, "user_id" => user_id}),
    do: no_content(conn, Channels.remove_user(conn.assigns.current_user, id, user_id))

  def add_group(conn, %{"id" => id, "group_id" => group_id}),
    do: no_content(conn, Channels.add_group(conn.assigns.current_user, id, group_id))

  def remove_group(conn, %{"id" => id, "group_id" => group_id}),
    do: no_content(conn, Channels.remove_group(conn.assigns.current_user, id, group_id))

  defp no_content(conn, :ok), do: send_resp(conn, 204, "")
  defp no_content(_conn, error), do: error
end
