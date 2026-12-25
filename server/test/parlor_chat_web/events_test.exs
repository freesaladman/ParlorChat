defmodule ParlorChatWeb.EventsTest do
  use ParlorChatWeb.ConnCase, async: false

  import Phoenix.ChannelTest, except: [connect: 2, connect: 3]
  import ParlorChatWeb.ApiHelpers

  require Phoenix.ChannelTest

  alias ParlorChatWeb.UserSocket

  setup %{conn: conn} do
    register(conn, "alice")
    bob = register(conn, "bob")
    %{admin: token(conn, "alice"), bob: bob, bob_token: token(conn, "bob")}
  end

  defp open(token) do
    Phoenix.ChannelTest.connect(UserSocket, %{}, connect_info: %{auth_token: token})
  end

  defp join_events(token) do
    {:ok, socket} = open(token)
    {:ok, reply, socket} = subscribe_and_join(socket, "events", %{})
    # So a test can watch the channel stop.
    Process.unlink(socket.channel_pid)
    Process.monitor(socket.channel_pid)
    {reply, socket}
  end

  defp channel(conn, token, name, private) do
    body = %{name: name, private: private}
    {201, %{"channel" => %{"id" => id}}} = api(conn, :post, "/channels", body, token)
    id
  end

  defp say(conn, token, channel_id) do
    path = "/channels/#{channel_id}/messages"
    {201, %{"message" => %{"id" => id}}} = api(conn, :post, path, %{content: "hi"}, token)
    id
  end

  # Once the channel has handled what was published, anything due has been pushed.
  defp refute_events(socket) do
    _ = :sys.get_state(socket.channel_pid)
    refute_receive %Phoenix.Socket.Message{}, 0
  end

  defp handshake(conn, token) do
    protocols = "phoenix, base64url.bearer.phx." <> Base.url_encode64(token, padding: false)

    conn
    |> Map.update!(:req_headers, &[{"host", conn.host} | &1])
    |> put_req_header("connection", "upgrade")
    |> put_req_header("upgrade", "websocket")
    |> put_req_header("sec-websocket-version", "13")
    |> put_req_header("sec-websocket-key", Base.encode64(:crypto.strong_rand_bytes(16)))
    |> put_req_header("sec-websocket-protocol", protocols)
    |> dispatch(ParlorChatWeb.Endpoint, :get, "/api/v1/socket/websocket?vsn=2.0.0")
  end

  # The other tests skip the handshake, so this is the one that covers how the token gets in.
  test "the websocket handshake takes the token from a subprotocol", %{conn: conn, admin: admin} do
    assert handshake(conn, admin).state == :upgraded
    assert handshake(conn, "nope").status == 403
  end

  test "a bad token can't connect" do
    for token <- [nil, "nope", "bot.nope"], do: assert(open(token) == :error)
  end

  test "pushes message events", %{conn: conn, admin: admin, bob_token: bob} do
    general = channel(conn, admin, "general", false)
    {%{channels: [%{name: "general"}]}, _socket} = join_events(bob)

    id = say(conn, admin, general)
    assert_push "message_created", %{message: %{id: ^id, author: author}}
    refute Map.has_key?(author, :email)

    path = "/channels/#{general}/messages/#{id}"
    {200, _} = api(conn, :patch, path, %{content: "hello"}, admin)
    assert_push "message_updated", %{message: %{content: "hello"}}

    {204, _} = api(conn, :delete, path, %{}, admin)
    assert_push "message_deleted", %{id: ^id, channel_id: ^general}
  end

  test "outsiders hear nothing about private channels", %{conn: conn} = ctx do
    {%{channels: []}, socket} = join_events(ctx.bob_token)
    secret = channel(conn, ctx.admin, "secret", true)
    id = say(conn, ctx.admin, secret)
    {200, _} = api(conn, :patch, "/channels/#{secret}", %{name: "hidden"}, ctx.admin)
    {204, _} = api(conn, :delete, "/channels/#{secret}/messages/#{id}", %{}, ctx.admin)
    {204, _} = api(conn, :delete, "/channels/#{secret}", %{}, ctx.admin)
    refute_events(socket)
  end

  test "channels appear and disappear with access", %{conn: conn} = ctx do
    secret = channel(conn, ctx.admin, "secret", true)
    {%{channels: []}, socket} = join_events(ctx.bob_token)

    {201, %{"group" => %{"id" => group}}} =
      api(conn, :post, "/groups", %{name: "raiders"}, ctx.admin)

    {204, _} = api(conn, :put, "/channels/#{secret}/groups/#{group}", %{}, ctx.admin)
    member = "/groups/#{group}/members/#{ctx.bob["id"]}"

    {204, _} = api(conn, :put, member, %{}, ctx.admin)
    assert_push "channel_created", %{channel: %{id: ^secret, member: true}}

    {204, _} = api(conn, :delete, member, %{}, ctx.admin)
    assert_push "channel_deleted", %{id: ^secret}

    say(conn, ctx.admin, secret)
    refute_events(socket)

    by_name = "/channels/#{secret}/users/#{ctx.bob["id"]}"
    {204, _} = api(conn, :put, by_name, %{}, ctx.admin)
    assert_push "channel_created", %{channel: %{id: ^secret}}

    {200, _} = api(conn, :patch, "/channels/#{secret}", %{name: "plans"}, ctx.admin)
    assert_push "channel_updated", %{channel: %{name: "plans"}}

    {204, _} = api(conn, :delete, "/channels/#{secret}", %{}, ctx.admin)
    assert_push "channel_deleted", %{id: ^secret}
  end

  test "an admin not in a private channel doesn't get its messages", %{conn: conn} = ctx do
    {201, %{"group" => %{"id" => group}}} =
      api(conn, :post, "/groups", %{name: "mods", manage_channels: true}, ctx.admin)

    {204, _} = api(conn, :put, "/groups/#{group}/members/#{ctx.bob["id"]}", %{}, ctx.admin)
    {_, socket} = join_events(ctx.admin)

    secret = channel(conn, ctx.bob_token, "secret", true)
    assert_push "channel_created", %{channel: %{member: false}}
    say(conn, ctx.bob_token, secret)
    refute_events(socket)
  end

  defp assert_cut_off(socket, conn, admin, channel_id) do
    say(conn, admin, channel_id)
    pid = socket.channel_pid
    assert_receive {:DOWN, _, :process, ^pid, {:shutdown, :unauthorized}}
    refute_receive %Phoenix.Socket.Message{event: "message_created"}, 0
  end

  test "logging out stops the events", %{conn: conn, admin: admin, bob_token: bob} do
    general = channel(conn, admin, "general", false)
    {_, socket} = join_events(bob)
    {:ok, waiting} = open(bob)

    {204, _} = api(conn, :delete, "/sessions/current", %{}, bob)
    assert_cut_off(socket, conn, admin, general)

    assert open(bob) == :error
    assert {:error, %{reason: "unauthorized"}} = subscribe_and_join(waiting, "events", %{})
  end

  test "requiring MFA stops the events", %{conn: conn, admin: admin, bob_token: bob} do
    general = channel(conn, admin, "general", false)
    {_, socket} = join_events(bob)

    {200, _} = api(conn, :patch, "/settings", %{mfa_required: true}, admin)
    assert_cut_off(socket, conn, admin, general)
  end

  test "resetting the password stops the events", %{conn: conn, admin: admin, bob_token: bob} do
    general = channel(conn, admin, "general", false)
    {_, socket} = join_events(bob)

    {202, %{"reset_id" => id}} = api(conn, :post, "/password-resets", %{email: "bob@example.com"})
    body = %{reset_id: id, code: emailed_code("bob@example.com"), password: "a new long password"}
    {204, _} = api(conn, :post, "/password-resets/confirm", body)

    assert_cut_off(socket, conn, admin, general)
  end

  test "replacing a bot's token or deleting it stops the events", %{conn: conn, admin: admin} do
    general = channel(conn, admin, "general", false)

    {201, %{"bot" => %{"id" => id}, "token" => first}} =
      api(conn, :post, "/bots", %{username: "helper"}, admin)

    {_, socket} = join_events(first)
    {200, %{"token" => second}} = api(conn, :post, "/bots/#{id}/token", %{}, admin)
    assert_cut_off(socket, conn, admin, general)

    {_, socket} = join_events(second)
    {204, _} = api(conn, :delete, "/bots/#{id}", %{}, admin)
    assert_cut_off(socket, conn, admin, general)
  end
end
