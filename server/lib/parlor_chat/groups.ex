defmodule ParlorChat.Groups do
  @moduledoc """
  Permission groups. Admins manage them, and have every permission without
  being in one. People and bots can both be members.
  """

  import Ecto.Query

  alias ParlorChat.Accounts
  alias ParlorChat.Accounts.User
  alias ParlorChat.Groups.{Group, Member}
  alias ParlorChat.{Events, Repo}

  @permissions [:manage_channels, :manage_messages]

  @doc "Whether the user has a permission, from being an admin or from any of their groups."
  def can?(%User{admin: true, bot: false}, permission) when permission in @permissions, do: true

  def can?(%User{id: user_id}, permission) when permission in @permissions do
    Repo.exists?(
      from g in Group,
        join: m in Member,
        on: m.group_id == g.id,
        where: m.user_id == ^user_id and field(g, ^permission)
    )
  end

  def list, do: Repo.all(from g in Group, order_by: g.name, preload: :members)

  def fetch(id) do
    with {:ok, id} <- Ecto.UUID.cast(id),
         %Group{} = group <- Repo.get(Group, id) do
      {:ok, Repo.preload(group, :members)}
    else
      _ -> {:error, :not_found}
    end
  end

  def create(attrs), do: %Group{members: []} |> Group.changeset(attrs) |> Repo.insert()

  def update(id, attrs) do
    with {:ok, group} <- fetch(id) do
      group |> Group.changeset(attrs) |> Repo.update() |> Events.publish(:access_changed)
    end
  end

  def delete(id) do
    with {:ok, group} <- fetch(id),
         {:ok, _} <- Repo.delete(group),
         do: Events.publish(:ok, :access_changed)
  end

  def add_member(group_id, user_id) do
    Repo.transact(fn ->
      with {:ok, group} <- fetch(group_id),
           {:ok, user} <- Accounts.fetch_user(user_id) do
        Repo.insert!(%Member{group_id: group.id, user_id: user.id}, on_conflict: :nothing)
        {:ok, :added}
      end
    end)
    |> ok()
    |> Events.publish(:access_changed)
  end

  def remove_member(group_id, user_id) do
    with {:ok, group} <- fetch(group_id),
         {:ok, user} <- Accounts.fetch_user(user_id) do
      Repo.delete_all(from m in Member, where: m.group_id == ^group.id and m.user_id == ^user.id)
      Events.publish(:ok, :access_changed)
    end
  end

  defp ok({:ok, _}), do: :ok
  defp ok(error), do: error
end
