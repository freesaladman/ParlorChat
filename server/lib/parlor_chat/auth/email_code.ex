defmodule ParlorChat.Auth.EmailCode do
  @moduledoc "One-time codes sent by email. Each works once, for 15 minutes and 5 tries."

  use Ecto.Schema

  import Ecto.Query

  alias ParlorChat.{Repo, Secrets}

  @max_attempts 5
  @lifetime_minutes 15

  @primary_key {:id, :binary_id, autogenerate: true}
  schema "email_codes" do
    field :purpose, :string
    field :user_id, :binary_id
    field :code_hash, :binary
    field :attempts, :integer, default: 0
    field :expires_at, :utc_datetime
  end

  @doc "Creates a code and returns `{id, code}`. The id goes to the client, the code by email."
  def issue(purpose, user_id \\ nil) do
    now = DateTime.utc_now(:second)
    Repo.delete_all(from c in __MODULE__, where: c.expires_at <= ^now)

    id = Ecto.UUID.generate()
    code = random_code()

    Repo.insert!(%__MODULE__{
      id: id,
      purpose: purpose,
      user_id: user_id,
      code_hash: Secrets.hash(id <> code),
      expires_at: DateTime.add(now, @lifetime_minutes, :minute)
    })

    {id, code}
  end

  @doc "Counts an attempt and returns the entry if the code is right. Does not use it up."
  def check(purpose, id, code) do
    with {:ok, id} <- Ecto.UUID.cast(id),
         query =
           from(c in __MODULE__,
             where:
               c.id == ^id and c.purpose == ^purpose and c.attempts < @max_attempts and
                 c.expires_at > ^DateTime.utc_now()
           ),
         {1, _} <- Repo.update_all(query, inc: [attempts: 1]),
         %__MODULE__{} = entry <- Repo.get(__MODULE__, id),
         true <- Plug.Crypto.secure_compare(entry.code_hash, Secrets.hash(id <> code)) do
      {:ok, entry}
    else
      _ -> {:error, :invalid_code}
    end
  end

  @doc "Uses up a checked code. Errors if another request got there first."
  def consume(%__MODULE__{id: id}) do
    case Repo.delete_all(from c in __MODULE__, where: c.id == ^id) do
      {1, _} -> :ok
      {0, _} -> {:error, :invalid_code}
    end
  end

  def delete_for_user(user_id),
    do: Repo.delete_all(from c in __MODULE__, where: c.user_id == ^user_id)

  defp random_code do
    <<number::unsigned-64>> = :crypto.strong_rand_bytes(8)
    number |> rem(100_000_000) |> Integer.to_string() |> String.pad_leading(8, "0")
  end
end
