defmodule ParlorChat.Auth.TotpDevice do
  use Ecto.Schema

  @primary_key {:user_id, :binary_id, autogenerate: false}
  schema "totp_devices" do
    field :secret, :binary, redact: true
    field :last_step, :integer, default: 0
    field :confirmed_at, :utc_datetime
  end
end
