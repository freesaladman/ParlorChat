defmodule ParlorChatWeb.HealthControllerTest do
  use ParlorChatWeb.ConnCase, async: true

  test "GET /api/health", %{conn: conn} do
    assert conn |> get("/api/health") |> json_response(200) == %{"status" => "ok"}
  end
end
