defmodule ParlorChat.Events do
  @moduledoc """
  Tells the rest of the server what changed, after it is saved. Events go to
  every subscriber, so whoever passes one on to a user has to check that the
  user may see it.

    * `{:message_created, message}` and `{:message_updated, message}`, with `user` loaded
    * `{:message_deleted, message}`
    * `:access_changed` - channels, or who can see them, may have changed
  """

  @topic "chat"

  def subscribe, do: Phoenix.PubSub.subscribe(ParlorChat.PubSub, @topic)

  @doc "Publishes `event` if `result` is a success, and returns `result`."
  def publish(:ok, event), do: tap(:ok, fn _ -> broadcast(event) end)

  def publish({:ok, value} = result, event) when is_function(event, 1),
    do: tap(result, fn _ -> broadcast(event.(value)) end)

  def publish({:ok, _} = result, event), do: tap(result, fn _ -> broadcast(event) end)
  def publish(error, _event), do: error

  defp broadcast(event), do: Phoenix.PubSub.broadcast!(ParlorChat.PubSub, @topic, event)
end
