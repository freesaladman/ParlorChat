defmodule ParlorChat.Messages do
  @moduledoc """
  Messages in channels. Everything here first checks that the user can read the
  channel. People edit only their own messages; deleting someone else's takes
  `manage_messages`.
  """

  import Ecto.Query

  alias ParlorChat.Accounts.User
  alias ParlorChat.{Channels, Events, Groups, RateLimit, Repo}
  alias ParlorChat.Messages.Message

  @default_limit 50
  @max_limit 100
  # Sends and edits together, per account, per 15 minutes.
  @send_limit 600
  @max_id 9_223_372_036_854_775_807

  @doc """
  A page of a channel's messages, oldest first: the newest ones, or with a
  `"before"` or `"after"` message id the ones next to it. `has_more` says
  whether there are more in that direction.
  """
  def list(%User{} = user, channel_id, params) do
    with {:ok, channel} <- Channels.fetch_readable(user, channel_id),
         {:ok, limit} <- number(params["limit"], @default_limit),
         {:ok, before} <- number(params["before"], nil),
         {:ok, later} <- number(params["after"], nil),
         true <- is_nil(before) or is_nil(later) do
      limit = min(limit, @max_limit)
      query = from m in Message, where: m.channel_id == ^channel.id, preload: :user

      query =
        cond do
          later -> from m in query, where: m.id > ^later, order_by: [asc: m.id]
          before -> from m in query, where: m.id < ^before, order_by: [desc: m.id]
          true -> from m in query, order_by: [desc: m.id]
        end

      {page, rest} = query |> limit(^(limit + 1)) |> Repo.all() |> Enum.split(limit)
      page = if later, do: page, else: Enum.reverse(page)
      {:ok, %{messages: page, has_more: rest != []}}
    else
      false -> {:error, :invalid_request}
      error -> error
    end
  end

  def create(%User{} = user, channel_id, attrs) do
    Repo.transact(fn ->
      with {:ok, channel} <- Channels.fetch_readable(user, channel_id),
           :ok <- RateLimit.check({:message, user.id}, @send_limit),
           changeset =
             Message.changeset(%Message{channel_id: channel.id, user_id: user.id}, attrs),
           {:ok, message} <- Repo.insert(changeset) do
        {:ok, %{message | user: user}}
      end
    end)
    |> Events.publish(&{:message_created, &1})
  end

  def update(%User{} = user, channel_id, id, attrs) do
    Repo.transact(fn ->
      with {:ok, message} <- fetch(user, channel_id, id),
           true <- message.user_id == user.id,
           :ok <- RateLimit.check({:message, user.id}, @send_limit) do
        changeset = Message.changeset(message, attrs)

        changeset =
          if changeset.changes == %{},
            do: changeset,
            else: Ecto.Changeset.put_change(changeset, :edited_at, DateTime.utc_now(:second))

        Repo.update(changeset)
      else
        false -> {:error, :forbidden}
        error -> error
      end
    end)
    |> Events.publish(&{:message_updated, &1})
  end

  def delete(%User{} = user, channel_id, id) do
    Repo.transact(fn ->
      with {:ok, message} <- fetch(user, channel_id, id),
           true <- message.user_id == user.id or Groups.can?(user, :manage_messages) do
        Repo.delete(message)
      else
        false -> {:error, :forbidden}
        error -> error
      end
    end)
    |> Events.publish(&{:message_deleted, &1})
    |> case do
      {:ok, _} -> :ok
      error -> error
    end
  end

  defp fetch(user, channel_id, id) do
    with {:ok, channel} <- Channels.fetch_readable(user, channel_id),
         {:ok, id} <- number(id, nil),
         %Message{} = message <- Repo.get_by(Message, id: id, channel_id: channel.id) do
      {:ok, Repo.preload(message, :user)}
    else
      _ -> {:error, :not_found}
    end
  end

  defp number(nil, default), do: {:ok, default}

  defp number(value, _default) when is_binary(value) do
    case Integer.parse(value) do
      {number, ""} when number > 0 and number <= @max_id -> {:ok, number}
      _ -> {:error, :invalid_request}
    end
  end

  defp number(_, _), do: {:error, :invalid_request}
end
