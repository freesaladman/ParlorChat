defmodule ParlorChat.Accounts.Bot do
  @moduledoc "What a bot has on top of its `User`: the token it uses instead of logging in."

  use Ecto.Schema

  @primary_key false
  schema "bots" do
    belongs_to :user, ParlorChat.Accounts.User, type: :binary_id, primary_key: true
    field :token_hash, :binary, redact: true
  end
end
