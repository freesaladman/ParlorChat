defmodule ParlorChat.Auth.RecoveryCode do
  use Ecto.Schema

  @primary_key {:id, :binary_id, autogenerate: true}
  schema "recovery_codes" do
    field :user_id, :binary_id
    field :code_hash, :binary
  end
end
