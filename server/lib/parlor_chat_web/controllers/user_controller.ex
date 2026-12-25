defmodule ParlorChatWeb.UserController do
  use ParlorChatWeb, :controller

  alias ParlorChat.Accounts
  alias ParlorChatWeb.UserJSON

  def index(conn, _params),
    do: json(conn, %{users: Enum.map(Accounts.list_users(), &UserJSON.public/1)})
end
