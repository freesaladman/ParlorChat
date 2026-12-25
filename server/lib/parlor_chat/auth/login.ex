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
        {:ok, Sessions.create(user, false)}
    end
  end

  def complete(mfa_token, code) do
    with {:ok, {user_id, epoch, code_id}} <- Secrets.verify(mfa_token, @challenge_seconds),
         %User{auth_epoch: ^epoch} = user <- Repo.get(User, user_id) do
      with :ok <- verify_factor(user, code_id, code), do: {:ok, user, Sessions.create(user, true)}
    else
      _ -> {:error, :invalid_mfa_token}
    end
  end

  defp verify_factor(user, nil, code), do: Totp.verify(user, code)

  defp verify_factor(user, code_id, code) do
    # The app may have been turned on since this login started.
    if Totp.enabled?(user) do
      {:error, :invalid_mfa_token}
    else
      with {:ok, entry} <- EmailCode.check("login", code_id, code), do: EmailCode.consume(entry)
    end
  end

  defp challenge(user, code_id), do: Secrets.sign({user.id, user.auth_epoch, code_id})
end
