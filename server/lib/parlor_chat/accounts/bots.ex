defmodule ParlorChat.Accounts.Bots do
  @moduledoc """
  Bot accounts. A bot is a `User` with `bot: true` and no email, so it goes
  through the same permission checks as people. It is never an admin.
  """

  import Ecto.Query

  alias ParlorChat.Accounts.{Bot, User}
  alias ParlorChat.{Repo, Secrets}

  # Session tokens never contain a dot, so the two kinds can't be mixed up.
  @prefix "bot."

  def list, do: Repo.all(from u in User, where: u.bot, order_by: u.username)

  @doc "Creates a bot. Returns its token, which can't be read again later."
  def create(attrs) do
    token = new_token()

    Repo.transact(fn ->
      with {:ok, user} <- attrs |> User.bot_changeset() |> Repo.insert() do
        Repo.insert!(%Bot{user_id: user.id, token_hash: Secrets.hash(token)})
        {:ok, {user, token}}
      end
    end)
  end

  @doc "Gives a bot a new token. The old one stops working right away."
  def replace_token(id) do
    token = new_token()

    with {:ok, id} <- Ecto.UUID.cast(id),
         {1, _} <-
           Repo.update_all(from(b in Bot, where: b.user_id == ^id),
             set: [token_hash: Secrets.hash(token)]
           ) do
      {:ok, token}
    else
      _ -> {:error, :not_found}
    end
  end

  def delete(id) do
    with {:ok, id} <- Ecto.UUID.cast(id),
         {1, _} <- Repo.delete_all(from u in User, where: u.id == ^id and u.bot) do
      :ok
    else
      _ -> {:error, :not_found}
    end
  end

  def token?(token), do: String.starts_with?(token, @prefix)

  def fetch_by_token(token) do
    query =
      from u in User,
        join: b in Bot,
        on: b.user_id == u.id,
        where: b.token_hash == ^Secrets.hash(token)

    case Repo.one(query) do
      nil -> :error
      user -> {:ok, user}
    end
  end

  defp new_token, do: @prefix <> Secrets.random_token()
end
