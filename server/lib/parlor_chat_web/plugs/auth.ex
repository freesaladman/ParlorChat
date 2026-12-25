defmodule ParlorChatWeb.Plugs.Auth do
  @moduledoc """
  `plug Auth, :user` requires a valid bearer token and assigns `current_user` and
  `current_session`. `plug Auth, :admin` goes after it and requires an admin.
  """

  import Plug.Conn

  alias ParlorChat.Accounts.Sessions
  alias ParlorChatWeb.FallbackController

  def init(level) when level in [:user, :admin], do: level

  def call(conn, :user) do
    with ["Bearer " <> token] <- get_req_header(conn, "authorization"),
         {:ok, session} <- Sessions.fetch(token) do
      conn |> assign(:current_session, session) |> assign(:current_user, session.user)
    else
      _ -> conn |> FallbackController.call({:error, :unauthorized}) |> halt()
    end
  end

  def call(%{assigns: %{current_user: %{admin: true}}} = conn, :admin), do: conn

  def call(conn, :admin), do: conn |> FallbackController.call({:error, :forbidden}) |> halt()
end
