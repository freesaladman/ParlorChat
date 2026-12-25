defmodule ParlorChatWeb.Plugs.Auth do
  @moduledoc """
  Checks who is calling. The first is needed before the others:

    * `plug Auth, :user` - a person or a bot with a valid token. Assigns
      `current_user`, and for people `current_session`.
    * `plug Auth, :person` - not a bot. For anything about logging in.
    * `plug Auth, :admin` - an admin. Bots never are.
  """

  import Plug.Conn

  alias ParlorChat.Accounts
  alias ParlorChatWeb.FallbackController

  def init(level) when level in [:user, :person, :admin], do: level

  def call(conn, :user) do
    with ["Bearer " <> token] <- get_req_header(conn, "authorization"),
         {:ok, user, session, _credential} <- Accounts.authenticate(token) do
      conn |> assign(:current_user, user) |> assign(:current_session, session)
    else
      _ -> refuse(conn, :unauthorized)
    end
  end

  def call(%{assigns: %{current_user: %{bot: false}}} = conn, :person), do: conn
  def call(conn, :person), do: refuse(conn, :bots_not_allowed)

  def call(%{assigns: %{current_user: %{admin: true, bot: false}}} = conn, :admin), do: conn
  def call(conn, :admin), do: refuse(conn, :forbidden)

  defp refuse(conn, reason), do: conn |> FallbackController.call({:error, reason}) |> halt()
end
