defmodule ParlorChatWeb.BotsTest do
  use ParlorChatWeb.ConnCase, async: false

  import ParlorChatWeb.ApiHelpers

  setup %{conn: conn} do
    register(conn, "alice")
    %{admin: token(conn, "alice")}
  end

  defp create_bot(conn, admin, name \\ "helper") do
    {201, %{"bot" => bot, "token" => token}} = api(conn, :post, "/bots", %{username: name}, admin)
    {bot, token}
  end

  test "a bot uses the API as itself", %{conn: conn, admin: admin} do
    {%{"id" => id}, token} = create_bot(conn, admin)

    assert {200, %{"user" => user}} = api(conn, :get, "/me", %{}, token)
    assert %{"id" => ^id, "username" => "helper", "bot" => true, "admin" => false} = user
    assert user["email"] == nil
    assert {200, _} = api(conn, :get, "/settings", %{}, token)

    assert {200, %{"bots" => [%{"id" => ^id} = listed]}} = api(conn, :get, "/bots", %{}, admin)
    refute Map.has_key?(listed, "token")
  end

  test "several bots can exist, but usernames are shared with people", %{conn: conn, admin: admin} do
    create_bot(conn, admin, "one")
    create_bot(conn, admin, "two")

    for name <- ["one", "ALICE", "no spaces", nil, 5] do
      assert {422, %{"error" => %{"fields" => %{"username" => _}}}} =
               api(conn, :post, "/bots", %{username: name}, admin)
    end

    signup = %{email: "x@example.com", username: "one", password: password()}
    assert {422, _} = api(conn, :post, "/registrations", signup)
  end

  test "extra fields can't make a bot an admin", %{conn: conn, admin: admin} do
    body = %{username: "sneaky", admin: true, bot: false, email: "s@example.com"}
    {201, %{"token" => token}} = api(conn, :post, "/bots", body, admin)
    assert {200, %{"user" => user}} = api(conn, :get, "/me", %{}, token)
    assert %{"admin" => false, "bot" => true, "email" => nil} = user
  end

  test "only admins manage bots", %{conn: conn, admin: admin} do
    {%{"id" => id}, bot} = create_bot(conn, admin)
    register(conn, "bob")

    for token <- [token(conn, "bob"), bot],
        {method, path} <- [
          get: "/bots",
          post: "/bots",
          post: "/bots/#{id}/token",
          delete: "/bots/#{id}",
          patch: "/settings"
        ] do
      assert {403, "forbidden"} = conn |> api(method, path, %{}, token) |> error_code()
    end
  end

  test "bots can't use anything about logging in", %{conn: conn, admin: admin} do
    {_, token} = create_bot(conn, admin)

    for {method, path} <- [
          delete: "/sessions/current",
          post: "/me/totp",
          post: "/me/totp/confirm",
          post: "/me/totp/disable"
        ] do
      assert {403, "bots_not_allowed"} = conn |> api(method, path, %{}, token) |> error_code()
    end
  end

  test "a new token replaces the old one", %{conn: conn, admin: admin} do
    {%{"id" => id}, old} = create_bot(conn, admin)
    assert {200, %{"token" => new}} = api(conn, :post, "/bots/#{id}/token", %{}, admin)
    assert {401, _} = api(conn, :get, "/me", %{}, old)
    assert {200, _} = api(conn, :get, "/me", %{}, new)
  end

  test "a deleted bot is gone, and people can't be deleted this way", %{conn: conn, admin: admin} do
    {%{"id" => id}, token} = create_bot(conn, admin)
    assert {204, nil} = api(conn, :delete, "/bots/#{id}", %{}, admin)
    assert {401, _} = api(conn, :get, "/me", %{}, token)

    {200, %{"user" => %{"id" => alice}}} = api(conn, :get, "/me", %{}, admin)

    for id <- [id, alice, "junk"] do
      assert {404, "not_found"} = conn |> api(:delete, "/bots/#{id}", %{}, admin) |> error_code()
      assert {404, _} = api(conn, :post, "/bots/#{id}/token", %{}, admin)
    end
  end

  test "requiring MFA doesn't stop bots", %{conn: conn, admin: admin} do
    {_, token} = create_bot(conn, admin)
    {200, _} = api(conn, :patch, "/settings", %{mfa_required: true}, admin)
    assert {200, _} = api(conn, :get, "/me", %{}, token)
  end
end
