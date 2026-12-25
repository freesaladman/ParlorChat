defmodule ParlorChat.Channels do
  @moduledoc """
  Channels and who can get into them.

  A user can read a channel if it is public, or if it is private and lists them
  or one of their groups. Admins also see the private channels they can't read,
  so they can manage them or add themselves. To everyone else a channel they
  can't see doesn't exist: the answer is `:not_found`.

  Changing a channel takes `manage_channels` as well as being able to see it.
  """

  import Ecto.Query

  alias ParlorChat.Accounts
  alias ParlorChat.Accounts.User
  alias ParlorChat.Channels.{Channel, GroupAccess, UserAccess}
  alias ParlorChat.{Events, Groups, Repo}

  @doc "The channels the user can see, by name."
  def list(%User{} = user), do: Repo.all(from c in visible(user), order_by: c.name)

  @doc "A channel the user can see, whether or not they can read it."
  def fetch(%User{} = user, id) do
    with {:ok, id} <- Ecto.UUID.cast(id),
         %Channel{} = channel <- Repo.one(from c in visible(user), where: c.id == ^id) do
      {:ok, channel}
    else
      _ -> {:error, :not_found}
    end
  end

  @doc "A channel the user can read and post in."
  def fetch_readable(%User{} = user, id) do
    case fetch(user, id) do
      {:ok, %{member: true} = channel} -> {:ok, channel}
      _ -> {:error, :not_found}
    end
  end

  def create(%User{} = user, attrs) do
    Repo.transact(fn ->
      with :ok <- permitted(user),
           {:ok, channel} <- %Channel{} |> Channel.changeset(attrs) |> Repo.insert() do
        if channel.private, do: insert_user(channel, user)
        fetch(user, channel.id)
      end
    end)
    |> Events.publish(:access_changed)
  end

  def update(%User{} = user, id, attrs) do
    Repo.transact(fn ->
      with {:ok, channel} <- fetch_managed(user, id),
           {:ok, updated} <- channel |> Channel.changeset(attrs) |> Repo.update() do
        # Whoever makes a channel private stays in it.
        if updated.private and not channel.private, do: insert_user(updated, user)
        fetch(user, updated.id)
      end
    end)
    |> Events.publish(:access_changed)
  end

  def delete(%User{} = user, id) do
    Repo.transact(fn ->
      with {:ok, channel} <- fetch_managed(user, id), do: Repo.delete(channel)
    end)
    |> ok()
    |> Events.publish(:access_changed)
  end

  @doc "The people and groups a private channel lists."
  def access(%User{} = user, id) do
    with {:ok, channel} <- fetch(user, id) do
      users =
        from u in User,
          join: a in UserAccess,
          on: a.user_id == u.id,
          where: a.channel_id == ^channel.id,
          order_by: u.username

      groups =
        from g in Groups.Group,
          join: a in GroupAccess,
          on: a.group_id == g.id,
          where: a.channel_id == ^channel.id,
          order_by: g.name,
          preload: :members

      {:ok, %{users: Repo.all(users), groups: Repo.all(groups)}}
    end
  end

  def add_user(%User{} = user, id, user_id) do
    change_access(user, id, fn channel ->
      with {:ok, added} <- Accounts.fetch_user(user_id), do: insert_user(channel, added)
    end)
  end

  def remove_user(%User{} = user, id, user_id) do
    change_access(user, id, fn channel ->
      with {:ok, removed} <- Accounts.fetch_user(user_id) do
        Repo.delete_all(
          from a in UserAccess, where: a.channel_id == ^channel.id and a.user_id == ^removed.id
        )
      end
    end)
  end

  def add_group(%User{} = user, id, group_id) do
    change_access(user, id, fn channel ->
      with {:ok, group} <- Groups.fetch(group_id) do
        row = %GroupAccess{channel_id: channel.id, group_id: group.id}
        Repo.insert!(row, on_conflict: :nothing)
      end
    end)
  end

  def remove_group(%User{} = user, id, group_id) do
    change_access(user, id, fn channel ->
      with {:ok, group} <- Groups.fetch(group_id) do
        Repo.delete_all(
          from a in GroupAccess, where: a.channel_id == ^channel.id and a.group_id == ^group.id
        )
      end
    end)
  end

  defp change_access(user, id, change) do
    Repo.transact(fn ->
      with {:ok, channel} <- fetch_managed(user, id) do
        case change.(channel) do
          {:error, reason} -> {:error, reason}
          result -> {:ok, result}
        end
      end
    end)
    |> ok()
    |> Events.publish(:access_changed)
  end

  defp fetch_managed(user, id) do
    with {:ok, channel} <- fetch(user, id),
         :ok <- permitted(user),
         do: {:ok, channel}
  end

  defp permitted(user),
    do: if(Groups.can?(user, :manage_channels), do: :ok, else: {:error, :forbidden})

  defp insert_user(channel, user) do
    Repo.insert!(%UserAccess{channel_id: channel.id, user_id: user.id}, on_conflict: :nothing)
  end

  # The one place that decides who sees what.
  defp visible(%User{id: user_id} = user) do
    listed =
      from a in UserAccess, where: a.user_id == ^user_id, select: a.channel_id

    through_group =
      from a in GroupAccess,
        join: m in Groups.Member,
        on: m.group_id == a.group_id,
        where: m.user_id == ^user_id,
        select: a.channel_id

    readable =
      dynamic(
        [c],
        not c.private or c.id in subquery(listed) or c.id in subquery(through_group)
      )

    see_all = user.admin and not user.bot
    condition = if see_all, do: true, else: readable

    from c in Channel, where: ^condition, select_merge: ^%{member: readable}
  end

  defp ok({:ok, _}), do: :ok
  defp ok(error), do: error
end
