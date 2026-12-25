defmodule ParlorChat.RateLimit do
  @moduledoc "In-memory rate limits. They reset when the server restarts."

  use Hammer, backend: :ets

  @window :timer.minutes(15)

  @doc "Counts one use of `key` and errors once it passes `limit` in 15 minutes."
  def check(key, limit) do
    # Hashed so a huge key can't fill up memory.
    case hit(:crypto.hash(:sha256, :erlang.term_to_binary(key)), @window, limit) do
      {:allow, _count} -> :ok
      {:deny, _retry_ms} -> {:error, :rate_limited}
    end
  end
end
