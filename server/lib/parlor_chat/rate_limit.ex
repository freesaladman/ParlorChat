defmodule ParlorChat.RateLimit do
  @moduledoc "In-memory rate limits. They reset when the server restarts."

  use Hammer, backend: :ets

  @window :timer.minutes(15)

  @doc "Counts one use of `key` and errors once it passes `limit` in 15 minutes."
  def check(key, limit) do
    case hit(key, @window, limit) do
      {:allow, _count} -> :ok
      {:deny, _retry_ms} -> {:error, :rate_limited}
    end
  end
end
