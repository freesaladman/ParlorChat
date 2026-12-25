defmodule ParlorChat.Auth.Login do
  @moduledoc """
  Takes a user who has proved who they are, asks for a second factor if one is
  needed, and starts a session. Every login system ends here.

  A user with an authenticator app must use it (or a recovery code). When the
  server requires MFA, everyone else gets a code by email. Email is never an
  alternative to the app, or a stolen mailbox would be enough to get in.
  """

  alias ParlorChat.Accounts.{Sessions, User}
  alias ParlorChat.Auth.{EmailCode, Totp}
  alias ParlorChat.{Notifier, RateLimit, Repo, Secrets, Settings}

  @challenge_seconds 15 * 60

  @doc "Returns `{:ok, token}`, or `{:mfa, method, mfa_token}` to finish with `complete/2`."
  def start(%User{} = user) do
    cond do
      Totp.enabled?(user) ->
        {:mfa, "totp", challenge(user, nil)}

      Settings.get().mfa_required ->
        with :ok <- RateLimit.check({:login_email, user.id}, 10) do
          {code_id, code} = EmailCode.issue("login", user.id)
          Notifier.login_code(user.email, code)
          {:mfa, "email", challenge(user, code_id)}
        end

      true ->
        open_session(user, :none)
    end
  end

  def complete(mfa_token, code) do
    with {:ok, {user_id, epoch, code_id}} <- Secrets.verify(mfa_token, @challenge_seconds),
         %User{auth_epoch: ^epoch} = user <- Repo.get(User, user_id) do
      with {:ok, factor} <- verify_factor(user, code_id, code),
           {:ok, token} <- open_session(user, factor),
           do: {:ok, user, token}
    else
      _ -> {:error, :login_expired}
    end
  end

  # Checking a password or code takes time, and the rules may have changed since:
  # a password reset, an authenticator app, a new server setting. This checks
  # them again in the same transaction that creates the session.
  defp open_session(%User{auth_epoch: epoch} = user, factor) do
    Repo.transact(fn ->
      with %User{auth_epoch: ^epoch} <- Repo.get(User, user.id),
           true <- factor == :totp or not Totp.enabled?(user),
           true <- factor != :none or not Settings.get().mfa_required do
        {:ok, Sessions.create(user, factor != :none)}
      else
        _ -> {:error, :login_expired}
      end
    end)
  end

  defp verify_factor(user, nil, code) do
    with :ok <- Totp.verify(user, code), do: {:ok, :totp}
  end

  defp verify_factor(_user, code_id, code) do
    with {:ok, entry} <- EmailCode.check("login", code_id, code),
         :ok <- EmailCode.consume(entry),
         do: {:ok, :email}
  end

  defp challenge(user, code_id), do: Secrets.sign({user.id, user.auth_epoch, code_id})
end
