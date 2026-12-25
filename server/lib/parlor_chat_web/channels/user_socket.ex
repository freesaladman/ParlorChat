defmodule ParlorChatWeb.UserSocket do
  @moduledoc "The websocket. Takes the same tokens as the REST API."

  use Phoenix.Socket

  alias ParlorChat.Accounts

  channel "events", ParlorChatWeb.EventsChannel

  @impl true
  def connect(_params, socket, connect_info) do
    case Accounts.authenticate(connect_info[:auth_token]) do
      {:ok, _user, _session, credential} -> {:ok, assign(socket, :credential, credential)}
      :error -> :error
    end
  end

  # Nothing disconnects sockets from outside: the channel checks every event.
  @impl true
  def id(_socket), do: nil
end
