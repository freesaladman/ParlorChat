defmodule ParlorChat.Accounts.Sessions do
  @moduledoc "Logged-in sessions. Only a hash of each token is stored."

  import Ecto.Query

  alias ParlorChat.Accounts.{Session, User}
  alias ParlorChat.{Repo, Secrets}

  @lifetime_days 60

  @doc "Starts a session and returns its token. `mfa` says whether a second factor was used."
  def create(%User{} = user, mfa) do
    now = DateTime.utc_now(:second)
    token = Secrets.random_token()
    Repo.delete_all(from s in Session, where: s.expires_at <= ^now)

    Repo.insert!(%Session{
      user_id: user.id,
      token_hash: Secrets.hash(token),
      mfa: mfa,
      expires_at: DateTime.add(now, @lifetime_days, :day)
    })

    token
  end

  @doc "Finds the live session for a token, with its user loaded."
  def fetch(token) do
    query =
      from s in Session,
        where: s.token_hash == ^Secrets.hash(token) and s.expires_at > ^DateTime.utc_now(),
        preload: :user

    case Repo.one(query) do
      nil -> :error
      session -> {:ok, session}
    end
  end

  def mark_mfa(%Session{id: id}) do
    Repo.update_all(from(s in Session, where: s.id == ^id), set: [mfa: true])
    :ok
  end

  def revoke(%Session{id: id}) do
    Repo.delete_all(from s in Session, where: s.id == ^id)
    :ok
  end

  def revoke_all(%User{id: user_id}) do
    Repo.delete_all(from s in Session, where: s.user_id == ^user_id)
    Repo.update_all(from(u in User, where: u.id == ^user_id), inc: [auth_epoch: 1])
    :ok
  end

  def revoke_without_mfa(%Session{id: except_id}) do
    Repo.delete_all(from s in Session, where: s.mfa == false and s.id != ^except_id)
    :ok
  end
end
