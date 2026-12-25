defmodule ParlorChat.Channels.UserAccess do
  use Ecto.Schema

  @primary_key false
  schema "channel_users" do
    field :channel_id, :binary_id, primary_key: true
    field :user_id, :binary_id, primary_key: true
  end
end
