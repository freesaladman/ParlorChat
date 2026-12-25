defmodule ParlorChat.Auth.Registration do
  @moduledoc "A sign-up waiting for its email code. Shares its id with the code's row."

  use Ecto.Schema

  @primary_key {:id, :binary_id, autogenerate: false}
  schema "registrations" do
    field :email, :string
    field :username, :string
    field :password, :string, virtual: true, redact: true
    field :password_hash, :string, redact: true
  end
end
