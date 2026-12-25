defmodule ParlorChat.Accounts do
  @moduledoc "Users, as the rest of the server sees them: people and bots alike."

  import Ecto.Query

  alias ParlorChat.Accounts.{Bots, Sessions, User}
  alias ParlorChat.{Repo, Secrets}

  @doc """
  Finds who a token belongs to. Returns the user, their session (nil for bots),
  and a credential to pass to `recheck/1` later without keeping the token.
  """
  def authenticate(token) when is_binary(token) do
    hash = Secrets.hash(token)

    if Bots.token?(token) do
      with {:ok, user} <- Bots.fetch_by_hash(hash), do: {:ok, user, nil, {:bot, hash}}
    else
      with {:ok, session} <- Sessions.fetch_by_hash(hash),
           do: {:ok, session.user, session, {:session, hash}}
    end
  end

  def authenticate(_), do: :error

  @doc "Whether a credential still works. Returns its user as they are now."
  def recheck({:bot, hash}), do: Bots.fetch_by_hash(hash)

  def recheck({:session, hash}) do
    with {:ok, session} <- Sessions.fetch_by_hash(hash), do: {:ok, session.user}
  end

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
