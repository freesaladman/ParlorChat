defmodule ParlorChat.Accounts do
  @moduledoc "Users, as the rest of the server sees them: people and bots alike."

  import Ecto.Query

  alias ParlorChat.Accounts.User
  alias ParlorChat.Repo

  def list_users, do: Repo.all(from u in User, order_by: u.username)

  def fetch_user(id) do
    with {:ok, id} <- Ecto.UUID.cast(id),
         %User{} = user <- Repo.get(User, id) do
      {:ok, user}
    else
      _ -> {:error, :not_found}
    end
  end
end
