defmodule ParlorChat.Settings do
  @moduledoc "Server-wide settings an admin can change. Always exactly one row."

  use Ecto.Schema

  import Ecto.Changeset
  import Ecto.Query

  alias ParlorChat.Accounts.Sessions
  alias ParlorChat.Repo

  schema "server_settings" do
    field :mfa_required, :boolean
    field :admin_claimed, :boolean
  end

  def get, do: Repo.get!(__MODULE__, 1)

  @doc """
  Updates the settings. Turning on `mfa_required` ends every session that was
  started without MFA, except the admin's own `current_session`.
  """
  def update(attrs, current_session) do
    changeset =
      get()
      |> cast(attrs, [:mfa_required])
      |> validate_required([:mfa_required])

    Repo.transact(fn ->
      with {:ok, settings} <- Repo.update(changeset) do
        if get_change(changeset, :mfa_required), do: Sessions.revoke_without_mfa(current_session)
        {:ok, settings}
      end
    end)
  end

  @doc "Returns true for exactly one caller, ever: the server's first account."
  def claim_admin? do
    query = from s in __MODULE__, where: s.id == 1 and s.admin_claimed == false
    {count, _} = Repo.update_all(query, set: [admin_claimed: true])
    count == 1
  end
end
