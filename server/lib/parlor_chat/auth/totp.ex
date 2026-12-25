defmodule ParlorChat.Auth.Totp do
  @moduledoc "Authenticator app codes, and the recovery codes that back them up."

  import Ecto.Query

  alias ParlorChat.Accounts.User
  alias ParlorChat.Auth.{RecoveryCode, TotpDevice}
  alias ParlorChat.{RateLimit, Repo, Secrets}

  @period 30
  @recovery_code_count 10

  def enabled?(%User{id: user_id}), do: Repo.exists?(confirmed(user_id))

  @doc "Creates a secret for the user to scan. Nothing changes until `confirm_setup/2`."
  def start_setup(%User{} = user) do
    Repo.transact(fn ->
      if enabled?(user) do
        {:error, :totp_already_enabled}
      else
        secret = NimbleTOTP.secret()

        Repo.insert!(%TotpDevice{user_id: user.id, secret: Secrets.encrypt(secret)},
          on_conflict: {:replace, [:secret, :last_step]},
          conflict_target: :user_id
        )

        uri = NimbleTOTP.otpauth_uri("ParlorChat:#{user.email}", secret, issuer: "ParlorChat")
        {:ok, %{secret: Base.encode32(secret, padding: false), otpauth_uri: uri}}
      end
    end)
  end

  @doc "Turns TOTP on once the app gives a valid code. Returns the recovery codes, once only."
  def confirm_setup(%User{id: user_id} = user, code) do
    pending = from d in TotpDevice, where: d.user_id == ^user_id and is_nil(d.confirmed_at)

    with :ok <- limit(user) do
      Repo.transact(fn ->
        with true <- use_totp(pending, code),
             {1, _} <- Repo.update_all(pending, set: [confirmed_at: DateTime.utc_now(:second)]) do
          {:ok, create_recovery_codes(user_id)}
        else
          _ -> {:error, :invalid_code}
        end
      end)
    end
  end

  @doc "Accepts an authenticator code or a recovery code. Either works only once."
  def verify(%User{id: user_id} = user, code) do
    with :ok <- limit(user) do
      if use_totp(confirmed(user_id), code) or use_recovery_code(user_id, code),
        do: :ok,
        else: {:error, :invalid_code}
    end
  end

  def disable(%User{id: user_id} = user, code) do
    with :ok <- verify(user, code) do
      Repo.transact(fn ->
        Repo.delete_all(from d in TotpDevice, where: d.user_id == ^user_id)
        Repo.delete_all(from r in RecoveryCode, where: r.user_id == ^user_id)
        {:ok, :disabled}
      end)
    end
  end

  defp limit(user), do: RateLimit.check({:mfa, user.id}, 10)

  defp confirmed(user_id),
    do: from(d in TotpDevice, where: d.user_id == ^user_id and not is_nil(d.confirmed_at))

  # Allows the previous code too, for slow typing and clock drift. Storing the
  # step stops a code from being used twice.
  defp use_totp(query, code) do
    now = System.os_time(:second)

    with %TotpDevice{} = device <- Repo.one(query),
         {:ok, secret} <- Secrets.decrypt(device.secret),
         time when is_integer(time) <-
           Enum.find([now, now - @period], &NimbleTOTP.valid?(secret, code, time: &1)) do
      step = div(time, @period)
      {count, _} = Repo.update_all(where(query, [d], d.last_step < ^step), set: [last_step: step])
      count == 1
    else
      _ -> false
    end
  end

  defp use_recovery_code(user_id, code) do
    hash = code |> normalize_recovery_code() |> Secrets.hash()

    {count, _} =
      Repo.delete_all(
        from r in RecoveryCode, where: r.user_id == ^user_id and r.code_hash == ^hash
      )

    count == 1
  end

  defp create_recovery_codes(user_id) do
    Repo.delete_all(from r in RecoveryCode, where: r.user_id == ^user_id)

    for _ <- 1..@recovery_code_count do
      <<first::binary-size(8), second::binary-size(8)>> =
        10 |> :crypto.strong_rand_bytes() |> Base.encode32(case: :lower)

      code = first <> "-" <> second

      Repo.insert!(%RecoveryCode{
        user_id: user_id,
        code_hash: code |> normalize_recovery_code() |> Secrets.hash()
      })

      code
    end
  end

  defp normalize_recovery_code(code),
    do: code |> String.downcase() |> String.replace(~r/[\s-]/, "")
end
