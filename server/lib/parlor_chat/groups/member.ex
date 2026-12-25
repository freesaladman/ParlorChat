defmodule ParlorChat.Groups.Member do
  use Ecto.Schema

  @primary_key false
  schema "group_members" do
    field :group_id, :binary_id, primary_key: true
    field :user_id, :binary_id, primary_key: true
  end
end
