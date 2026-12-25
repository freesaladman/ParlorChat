defmodule ParlorChat.Groups.Group do
  @moduledoc "A named set of people and bots, with the permissions it gives them."

  use Ecto.Schema

  import Ecto.Changeset

  @primary_key {:id, :binary_id, autogenerate: true}
  schema "groups" do
    field :name, :string
    field :manage_channels, :boolean, default: false
    field :manage_messages, :boolean, default: false

    many_to_many :members, ParlorChat.Accounts.User,
      join_through: "group_members",
      preload_order: [asc: :username]

    timestamps(type: :utc_datetime)
  end

  def changeset(group, attrs) do
    group
    |> cast(attrs, [:name, :manage_channels, :manage_messages])
    |> update_change(:name, &(&1 && String.trim(&1)))
    |> validate_required([:name, :manage_channels, :manage_messages])
    |> validate_length(:name, max: 32, count: :codepoints)
    |> unique_constraint(:name)
  end
end
