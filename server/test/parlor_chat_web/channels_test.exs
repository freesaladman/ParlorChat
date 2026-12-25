defmodule ParlorChatWeb.ChannelsTest do
  use ParlorChatWeb.ConnCase, async: false

  import ParlorChatWeb.ApiHelpers

  setup %{conn: conn} do
    alice = register(conn, "alice")
    bob = register(conn, "bob")
    carol = register(conn, "carol")

    %{
      alice: alice,
      admin: token(conn, "alice"),
      bob: bob,
      bob_token: token(conn, "bob"),
      carol: carol,
      carol_token: token(conn, "carol")
    }
  end

  defp channel(conn, token, name, private \\ false) do
    body = %{name: name, private: private}
    {201, %{"channel" => channel}} = api(conn, :post, "/channels", body, token)
    channel
  end

  defp names(conn, token) do
    {200, %{"channels" => channels}} = api(conn, :get, "/channels", %{}, token)
    Enum.map(channels, &{&1["name"], &1["member"]})
  end

  defp say(conn, token, channel, content) do
    path = "/channels/#{channel["id"]}/messages"
    {201, %{"message" => message}} = api(conn, :post, path, %{content: content}, token)
    message
  end

  defp contents(conn, token, channel, query \\ "") do
    path = "/channels/#{channel["id"]}/messages" <> query
    {200, %{"messages" => messages, "has_more" => more}} = api(conn, :get, path, %{}, token)
    {Enum.map(messages, & &1["content"]), more}
  end

  defp group(conn, admin, body, member) do
    {201, %{"group" => %{"id" => id}}} = api(conn, :post, "/groups", body, admin)
    {204, _} = api(conn, :put, "/groups/#{id}/members/#{member["id"]}", %{}, admin)
    id
  end

  test "a private channel looks like it doesn't exist to outsiders", ctx do
    %{conn: conn, admin: admin, bob_token: bob} = ctx
    secret = channel(conn, admin, "secret", true)
    message = say(conn, admin, secret, "hi")
    assert names(conn, bob) == []

    missing = Ecto.UUID.generate()

    for id <- [secret["id"], missing, "nope"],
        {method, path} <- [
          {:patch, "/channels/#{id}"},
          {:delete, "/channels/#{id}"},
          {:get, "/channels/#{id}/access"},
          {:put, "/channels/#{id}/users/#{ctx.bob["id"]}"},
          {:delete, "/channels/#{id}/users/#{ctx.alice["id"]}"},
          {:put, "/channels/#{id}/groups/#{missing}"},
          {:delete, "/channels/#{id}/groups/#{missing}"},
          {:get, "/channels/#{id}/messages"},
          {:post, "/channels/#{id}/messages"},
          {:patch, "/channels/#{id}/messages/#{message["id"]}"},
          {:delete, "/channels/#{id}/messages/#{message["id"]}"}
        ] do
      assert error_code(api(conn, method, path, %{content: "x"}, bob)) == {404, "not_found"},
             "#{method} #{path}"
    end
  end

  test "people and groups get into private channels, and can be removed", ctx do
    %{conn: conn, admin: admin, bob_token: bob, carol_token: carol} = ctx
    secret = channel(conn, admin, "secret", true)
    by_name = "/channels/#{secret["id"]}/users/#{ctx.bob["id"]}"
    {204, _} = api(conn, :put, by_name, %{}, admin)
    group_id = group(conn, admin, %{name: "raiders"}, ctx.carol)
    by_group = "/channels/#{secret["id"]}/groups/#{group_id}"
    {204, _} = api(conn, :put, by_group, %{}, admin)

    say(conn, bob, secret, "from bob")
    assert contents(conn, carol, secret) == {["from bob"], false}

    {200, %{"users" => users, "groups" => [%{"members" => [%{"username" => "carol"}]}]}} =
      api(conn, :get, "/channels/#{secret["id"]}/access", %{}, bob)

    assert Enum.map(users, & &1["username"]) == ["alice", "bob"]
    refute Enum.any?(users, &Map.has_key?(&1, "email"))

    {204, _} = api(conn, :delete, by_name, %{}, admin)
    {204, _} = api(conn, :delete, by_group, %{}, admin)
    assert names(conn, bob) == []
    assert names(conn, carol) == []
  end

  test "an admin sees a private channel but reads it only after joining", ctx do
    %{conn: conn, admin: admin, bob_token: bob} = ctx
    group(conn, admin, %{name: "mods", manage_channels: true}, ctx.bob)
    secret = channel(conn, bob, "secret", true)
    say(conn, bob, secret, "hi")

    assert names(conn, admin) == [{"secret", false}]
    path = "/channels/#{secret["id"]}/messages"
    assert error_code(api(conn, :get, path, %{}, admin)) == {404, "not_found"}

    {204, _} = api(conn, :put, "/channels/#{secret["id"]}/users/#{ctx.alice["id"]}", %{}, admin)
    assert contents(conn, admin, secret) == {["hi"], false}
  end

  test "changing channels takes manage_channels", ctx do
    %{conn: conn, admin: admin, bob_token: bob, carol_token: carol} = ctx
    general = channel(conn, admin, "General")
    assert general["name"] == "general"
    path = "/channels/#{general["id"]}"

    assert error_code(api(conn, :post, "/channels", %{name: "x"}, carol)) == {403, "forbidden"}
    assert error_code(api(conn, :patch, path, %{name: "x"}, carol)) == {403, "forbidden"}
    assert error_code(api(conn, :delete, path, %{}, carol)) == {403, "forbidden"}

    group(conn, admin, %{name: "mods", manage_channels: true}, ctx.bob)
    {200, %{"channel" => renamed}} = api(conn, :patch, path, %{name: "lobby"}, bob)
    assert renamed["name"] == "lobby"

    # Making it private keeps whoever did it.
    {200, %{"channel" => %{"member" => true}}} = api(conn, :patch, path, %{private: true}, bob)
    assert names(conn, carol) == []

    assert {422, "invalid_fields"} =
             error_code(api(conn, :post, "/channels", %{name: "Lobby"}, admin))

    assert {204, nil} = api(conn, :delete, path, %{}, bob)
    assert names(conn, admin) == []
  end

  test "editing and deleting messages", ctx do
    %{conn: conn, admin: admin, bob_token: bob, carol_token: carol} = ctx
    general = channel(conn, admin, "general")
    message = say(conn, bob, general, "helo")
    path = "/channels/#{general["id"]}/messages/#{message["id"]}"

    assert message["author"]["username"] == "bob"
    refute Map.has_key?(message["author"], "email")

    assert error_code(api(conn, :patch, path, %{content: "x"}, carol)) == {403, "forbidden"}
    assert error_code(api(conn, :patch, path, %{content: "x"}, admin)) == {403, "forbidden"}
    assert error_code(api(conn, :delete, path, %{}, carol)) == {403, "forbidden"}

    {200, %{"message" => edited}} = api(conn, :patch, path, %{content: "hello"}, bob)
    assert %{"content" => "hello", "edited_at" => at} = edited
    assert at

    other = channel(conn, admin, "other")
    wrong = "/channels/#{other["id"]}/messages/#{message["id"]}"
    assert error_code(api(conn, :delete, wrong, %{}, bob)) == {404, "not_found"}

    group(conn, admin, %{name: "mods", manage_messages: true}, ctx.carol)
    assert {204, nil} = api(conn, :delete, path, %{}, carol)
    assert contents(conn, bob, general) == {[], false}
  end

  test "history pages both ways", %{conn: conn, admin: admin} do
    general = channel(conn, admin, "general")
    ids = for n <- 1..5, do: say(conn, admin, general, "#{n}")["id"]
    third = Enum.at(ids, 2)

    assert contents(conn, admin, general) == {~w(1 2 3 4 5), false}
    assert contents(conn, admin, general, "?limit=2") == {~w(4 5), true}
    assert contents(conn, admin, general, "?limit=2&before=#{third}") == {~w(1 2), false}
    assert contents(conn, admin, general, "?limit=1&after=#{third}") == {~w(4), true}

    for query <- ["?limit=0", "?before=x", "?after=1&before=2", "?before[]=1"] do
      path = "/channels/#{general["id"]}/messages" <> query
      assert error_code(api(conn, :get, path, %{}, admin)) == {400, "invalid_request"}
    end

    path = "/channels/#{general["id"]}/messages"

    for body <- [%{}, %{content: "  "}, %{content: 5}, %{content: String.duplicate("a", 4001)}] do
      assert error_code(api(conn, :post, path, body, admin)) == {422, "invalid_fields"}
    end
  end

  test "bots follow the same rules, and their messages outlive them", ctx do
    %{conn: conn, admin: admin} = ctx

    {201, %{"bot" => bot, "token" => bot_token}} =
      api(conn, :post, "/bots", %{username: "helper"}, admin)

    secret = channel(conn, admin, "secret", true)
    path = "/channels/#{secret["id"]}/messages"
    assert error_code(api(conn, :get, path, %{}, bot_token)) == {404, "not_found"}

    {204, _} = api(conn, :put, "/channels/#{secret["id"]}/users/#{bot["id"]}", %{}, admin)
    say(conn, bot_token, secret, "beep")

    {204, _} = api(conn, :delete, "/bots/#{bot["id"]}", %{}, admin)
    {200, %{"messages" => [message]}} = api(conn, :get, path, %{}, admin)
    assert %{"content" => "beep", "author" => nil} = message
  end

  test "sending is rate limited", %{conn: conn, admin: admin} do
    general = channel(conn, admin, "general")
    path = "/channels/#{general["id"]}/messages"
    for _ <- 1..600, do: say(conn, admin, general, "x")

    assert error_code(api(conn, :post, path, %{content: "x"}, admin)) == {429, "rate_limited"}
  end
end
