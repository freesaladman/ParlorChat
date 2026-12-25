defmodule ParlorChatWeb.ChannelJSON do
  @moduledoc "Channel and message shapes, shared by the REST API and the socket."

  alias ParlorChatWeb.UserJSON

  def channel(channel),
    do: Map.take(channel, [:id, :name, :private, :member])

  def message(message) do
    %{
      id: message.id,
      channel_id: message.channel_id,
      author: message.user && UserJSON.public(message.user),
      content: message.content,
      created_at: message.inserted_at,
      edited_at: message.edited_at
    }
  end
end
