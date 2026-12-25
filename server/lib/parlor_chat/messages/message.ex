defmodule ParlorChat.Messages.Message do
  use Ecto.Schema

  import Ecto.Changeset

  schema "messages" do
    field :channel_id, :binary_id
    field :content, :string
    field :edited_at, :utc_datetime
    # Nil once the author is deleted.
    belongs_to :user, ParlorChat.Accounts.User, type: :binary_id
    timestamps(type: :utc_datetime, updated_at: false)
  end

  def changeset(message, attrs) do
    message
    |> cast(attrs, [:content])
    |> validate_required([:content])
    |> validate_length(:content, max: 4000, count: :codepoints)
  end
end
