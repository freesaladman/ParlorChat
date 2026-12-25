defmodule ParlorChat.Channels.Channel do
  use Ecto.Schema

  import Ecto.Changeset

  @primary_key {:id, :binary_id, autogenerate: true}
  schema "channels" do
    field :name, :string
    field :private, :boolean, default: false
    # Whether whoever asked can read it. Admins also see ones they can't.
    field :member, :boolean, virtual: true
    timestamps(type: :utc_datetime)
  end

  def changeset(channel, attrs) do
    channel
    |> cast(attrs, [:name, :private])
    |> update_change(:name, &(&1 && String.downcase(&1)))
    |> validate_required([:name, :private])
    |> validate_format(:name, ~r/\A[a-z0-9_-]{1,32}\z/,
      message: "must be 1 to 32 letters, numbers, dashes or underscores"
    )
    |> unique_constraint(:name)
  end
end
