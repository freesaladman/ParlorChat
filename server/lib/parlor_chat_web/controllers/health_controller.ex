defmodule ParlorChatWeb.HealthController do
  use ParlorChatWeb, :controller

  def show(conn, _params), do: json(conn, %{status: "ok"})
end
