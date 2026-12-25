defmodule ParlorChat.Accounts.User do
  use Ecto.Schema

  import Ecto.Changeset

  @primary_key {:id, :binary_id, autogenerate: true}
  schema "users" do
    field :email, :string
    field :username, :string
    field :admin, :boolean, default: false
    # Bots have a token instead of an email and a way to log in.
    field :bot, :boolean, default: false
    # Goes up when all sessions are revoked, which also voids half-finished logins.
    field :auth_epoch, :integer, default: 0
    timestamps(type: :utc_datetime)
  end

  @doc "Casts and checks the fields a person picks. Works on any schema that has them."
  def identity_changeset(struct, attrs) do
    struct
    |> cast(attrs, [:email, :username])
    |> update_change(:email, &normalize_email/1)
    |> validate_required([:email, :username])
    |> validate_format(:email, ~r/\A[^\s@,;<>"]+@[^\s@,;<>"]+\z/, message: "is not a valid email")
    |> validate_length(:email, max: 254)
    |> validate_username()
  end

  defp validate_username(changeset) do
    changeset
    |> update_change(:username, &(&1 && String.downcase(&1)))
    |> validate_format(:username, ~r/\A[a-z0-9_.]{2,32}\z/,
      message: "must be 2 to 32 letters, numbers, dots or underscores"
    )
  end

  def changeset(user, attrs) do
    user
    |> identity_changeset(attrs)
    |> unique_constraint(:email)
    |> unique_constraint(:username)
  end

  def bot_changeset(attrs) do
    %__MODULE__{bot: true}
    |> cast(attrs, [:username])
    |> validate_required([:username])
    |> validate_username()
    |> unique_constraint(:username)
  end

  def normalize_email(nil), do: nil
  def normalize_email(email), do: email |> String.trim() |> String.downcase()
end
