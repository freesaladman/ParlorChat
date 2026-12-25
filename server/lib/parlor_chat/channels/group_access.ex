defmodule ParlorChat.Channels.GroupAccess do
  use Ecto.Schema

  @primary_key false
  schema "channel_groups" do
    field :channel_id, :binary_id, primary_key: true
    field :group_id, :binary_id, primary_key: true
  end
end
