defmodule ParlorChatWeb.GroupsTest do
  use ParlorChatWeb.ConnCase, async: false

  import ParlorChatWeb.ApiHelpers

  alias ParlorChat.{Accounts, Groups}

  setup %{conn: conn} do
    register(conn, "alice")
    bob = register(conn, "bob")
    %{admin: token(conn, "alice"), bob: bob, bob_token: token(conn, "bob")}
  end

  defp can?(user, permission) do
    {:ok, user} = Accounts.fetch_user(user["id"])
    Groups.can?(user, permission)
  end

  test "users are listed without their emails", %{conn: conn, bob_token: bob_token} do
    {200, %{"users" => [alice, bob]}} = api(conn, :get, "/users", %{}, bob_token)
    assert %{"username" => "alice", "admin" => true, "bot" => false} = alice
    assert Map.keys(bob) == ~w(admin bot id username)
  end

  test "membership gives the group's permissions", %{conn: conn, admin: admin, bob: bob} do
    body = %{name: "Mods", manage_messages: true}
    {201, %{"group" => %{"id" => id}}} = api(conn, :post, "/groups", body, admin)
    refute can?(bob, :manage_messages)

    path = "/groups/#{id}/members/#{bob["id"]}"
    assert {204, nil} = api(conn, :put, path, %{}, admin)
    assert {204, nil} = api(conn, :put, path, %{}, admin)
    assert can?(bob, :manage_messages)
    refute can?(bob, :manage_channels)

    {200, %{"groups" => [%{"members" => [%{"username" => "bob"}]}]}} =
      api(conn, :get, "/groups", %{}, admin)

    {200, _} = api(conn, :patch, "/groups/#{id}", %{manage_channels: true}, admin)
    assert can?(bob, :manage_channels)

    assert {204, nil} = api(conn, :delete, path, %{}, admin)
    refute can?(bob, :manage_messages)
    assert {204, nil} = api(conn, :delete, "/groups/#{id}", %{}, admin)
    assert {200, %{"groups" => []}} = api(conn, :get, "/groups", %{}, admin)
  end

  test "only an admin changes groups", %{conn: conn, admin: admin, bob: bob, bob_token: token} do
    {201, %{"group" => %{"id" => id}}} =
      api(conn, :post, "/groups", %{name: "all", manage_channels: true}, admin)

    api(conn, :put, "/groups/#{id}/members/#{bob["id"]}", %{}, admin)

    for {method, path} <- [
          {:post, "/groups"},
          {:patch, "/groups/#{id}"},
          {:delete, "/groups/#{id}"},
          {:put, "/groups/#{id}/members/#{bob["id"]}"},
          {:delete, "/groups/#{id}/members/#{bob["id"]}"}
        ] do
      assert error_code(api(conn, method, path, %{name: "mine"}, token)) == {403, "forbidden"}
    end
  end

  test "bad input", %{conn: conn, admin: admin, bob: bob} do
    {201, %{"group" => %{"id" => id}}} = api(conn, :post, "/groups", %{name: "Mods"}, admin)

    for body <- [%{}, %{name: "mods"}, %{name: " "}, %{name: String.duplicate("a", 33)}] do
      assert {422, "invalid_fields"} = error_code(api(conn, :post, "/groups", body, admin))
    end

    assert {422, _} =
             error_code(api(conn, :patch, "/groups/#{id}", %{manage_channels: nil}, admin))

    for path <- ["/groups/nope/members/#{bob["id"]}", "/groups/#{id}/members/nope"] do
      assert {404, "not_found"} = error_code(api(conn, :put, path, %{}, admin))
    end
  end
end
