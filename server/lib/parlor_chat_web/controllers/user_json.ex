defmodule ParlorChatWeb.UserJSON do
  @doc "A user as they see themselves. Includes the email, so never send it to anyone else."
  def user(user), do: Map.take(user, [:id, :email, :username, :admin, :bot])
end
