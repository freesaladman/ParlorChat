defmodule ParlorChat.Secrets do
  @moduledoc "Hashing, encryption and signing, all keyed with the server's secret."

  @totp_salt "totp secret"
  @hash_salt "token hash"
  @sign_salt "mfa challenge"

  def random_token, do: Base.url_encode64(:crypto.strong_rand_bytes(32), padding: false)

  @doc "Keyed hash for storing codes and tokens. Not for passwords."
  def hash(value), do: :crypto.mac(:hmac, :sha256, key() <> @hash_salt, value)

  def encrypt(value), do: Plug.Crypto.encrypt(key(), @totp_salt, value)

  def decrypt(value), do: Plug.Crypto.decrypt(key(), @totp_salt, value, max_age: :infinity)

  def sign(value), do: Plug.Crypto.sign(key(), @sign_salt, value)

  def verify(token, max_age), do: Plug.Crypto.verify(key(), @sign_salt, token, max_age: max_age)

  defp key, do: Application.fetch_env!(:parlor_chat, :secret_key)
end
