defmodule ParlorChat.Auth.PasswordCredential do
  use Ecto.Schema

  @primary_key {:user_id, :binary_id, autogenerate: false}
  schema "password_credentials" do
    field :password_hash, :string, redact: true
    timestamps(type: :utc_datetime)
  end
end
