defmodule ParlorChatWeb.Plugs.IpRateLimit do
  @moduledoc """
  Limits requests per client address, for endpoints open to anyone.

  Behind a reverse proxy every request comes from the proxy, so set
  `TRUST_PROXY=true` there to use the address it adds to `x-forwarded-for`.
  """

  import Plug.Conn

  alias ParlorChat.RateLimit
  alias ParlorChatWeb.FallbackController

  @limit 100

  def init(opts), do: opts

  def call(conn, _opts) do
    case RateLimit.check({:ip, client_ip(conn)}, @limit) do
      :ok -> conn
      error -> conn |> FallbackController.call(error) |> halt()
    end
  end

  defp client_ip(conn) do
    forwarded = conn |> get_req_header("x-forwarded-for") |> List.last()

    # Only the last entry is from our proxy. Clients can fake the ones before it.
    if forwarded && Application.get_env(:parlor_chat, :trust_proxy, false),
      do: forwarded |> String.split(",") |> List.last() |> String.trim(),
      else: conn.remote_ip |> :inet.ntoa() |> to_string()
  end
end
