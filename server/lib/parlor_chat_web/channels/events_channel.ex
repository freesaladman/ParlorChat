defmodule ParlorChatWeb.EventsChannel do
  @moduledoc """
  Pushes a user everything they are allowed to see.

  Every event is checked when it is pushed, against the database: that the token
  still works and the user can still read the channel. So logout, a new bot
  token or being removed from a channel take effect without anything having to
  find the user's sockets.
  """

  use ParlorChatWeb, :channel

  alias ParlorChat.{Accounts, Channels, Events}
  alias ParlorChatWeb.ChannelJSON

  @impl true
  def join("events", _params, socket) do
    case Accounts.recheck(socket.assigns.credential) do
      {:ok, user} ->
        # Subscribe before reading, so no change falls in between.
        Events.subscribe()
        channels = channels(user)

        {:ok, %{channels: Map.values(channels) |> Enum.sort_by(& &1.name)},
         assign(socket, :channels, channels)}

      :error ->
        {:error, %{reason: "unauthorized"}}
    end
  end

  @impl true
  def handle_in(_event, _params, socket), do: {:noreply, socket}

  @impl true
  def handle_info(event, socket) do
    case Accounts.recheck(socket.assigns.credential) do
      {:ok, user} -> {:noreply, forward(event, user, socket)}
      :error -> {:stop, {:shutdown, :unauthorized}, socket}
    end
  end

  defp forward(:access_changed, user, socket) do
    before = socket.assigns.channels
    now = channels(user)

    for {id, _} <- before, not is_map_key(now, id) do
      push(socket, "channel_deleted", %{id: id})
    end

    for {id, channel} <- now, before[id] != channel do
      event = if is_map_key(before, id), do: "channel_updated", else: "channel_created"
      push(socket, event, %{channel: channel})
    end

    assign(socket, :channels, now)
  end

  defp forward({type, message}, user, socket) do
    with {:ok, _channel} <- Channels.fetch_readable(user, message.channel_id) do
      push(socket, Atom.to_string(type), payload(type, message))
    end

    socket
  end

  defp payload(:message_deleted, message), do: Map.take(message, [:id, :channel_id])
  defp payload(_, message), do: %{message: ChannelJSON.message(message)}

  defp channels(user),
    do: Map.new(Channels.list(user), &{&1.id, ChannelJSON.channel(&1)})
end
