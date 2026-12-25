defmodule ParlorChatWeb.GroupController do
  use ParlorChatWeb, :controller

  alias ParlorChat.Groups
  alias ParlorChatWeb.UserJSON

  action_fallback ParlorChatWeb.FallbackController

  def index(conn, _params), do: json(conn, %{groups: Enum.map(Groups.list(), &group/1)})

  def create(conn, params) do
    with {:ok, group} <- Groups.create(params),
         do: conn |> put_status(201) |> json(%{group: group(group)})
  end

  def update(conn, %{"id" => id} = params) do
    with {:ok, group} <- Groups.update(id, params), do: json(conn, %{group: group(group)})
  end

  def delete(conn, %{"id" => id}) do
    with :ok <- Groups.delete(id), do: send_resp(conn, 204, "")
  end

  def add_member(conn, %{"id" => id, "user_id" => user_id}) do
    with :ok <- Groups.add_member(id, user_id), do: send_resp(conn, 204, "")
  end

  def remove_member(conn, %{"id" => id, "user_id" => user_id}) do
    with :ok <- Groups.remove_member(id, user_id), do: send_resp(conn, 204, "")
  end

  defp group(group) do
    group
    |> Map.take([:id, :name, :manage_channels, :manage_messages])
    |> Map.put(:members, Enum.map(group.members, &UserJSON.public/1))
  end
end
