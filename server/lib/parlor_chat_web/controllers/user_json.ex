defmodule ParlorChatWeb.UserJSON do
  @doc "A user as they see themselves. Includes the email, so never send it to anyone else."
  def user(user), do: Map.take(user, [:id, :email, :username, :admin, :bot])

  @doc "A user as everyone else on the server sees them."
  def public(user), do: Map.take(user, [:id, :username, :admin, :bot])
end
