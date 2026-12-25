defmodule ParlorChatWeb.AccountsTest do
  use ParlorChatWeb.ConnCase, async: false

  import Ecto.Query

  alias ParlorChat.Accounts.{Session, Sessions, User}
  alias ParlorChat.Auth.{EmailCode, Login, Password, TotpDevice}
  alias ParlorChat.Repo

  @password "correct horse battery"

  defp api(conn, method, path, body \\ %{}, token \\ nil) do
    conn = put_req_header(conn, "content-type", "application/json")
    conn = if token, do: put_req_header(conn, "authorization", "Bearer " <> token), else: conn
    conn = dispatch(conn, @endpoint, method, "/api/v1" <> path, Jason.encode!(body))
    {conn.status, if(conn.resp_body == "", do: nil, else: Jason.decode!(conn.resp_body))}
  end

  defp error_code({status, %{"error" => %{"code" => code}}}), do: {status, code}

  defp emailed_code(to) do
    assert_receive {:email, %{to: [{_, ^to}], text_body: body}}
    [code] = Regex.run(~r/\b\d{8}\b/, body)
    code
  end

  defp register(conn, name) do
    email = "#{name}@example.com"
    body = %{email: email, username: name, password: @password}
    {202, %{"registration_id" => id}} = api(conn, :post, "/registrations", body)
    body = %{registration_id: id, code: emailed_code(email)}
    {201, %{"user" => user}} = api(conn, :post, "/registrations/confirm", body)
    user
  end

  defp login(conn, name, password \\ @password),
    do: api(conn, :post, "/sessions", %{email: "#{name}@example.com", password: password})

  defp token(conn, name) do
    {201, %{"token" => token}} = login(conn, name)
    token
  end

  defp enable_totp(conn, token) do
    {200, %{"secret" => secret}} = api(conn, :post, "/me/totp", %{password: @password}, token)
    secret = Base.decode32!(secret, padding: false)
    body = %{code: NimbleTOTP.verification_code(secret)}
    {200, %{"recovery_codes" => codes}} = api(conn, :post, "/me/totp/confirm", body, token)
    {secret, codes}
  end

  # Pretends time has passed since the last code, so a test can use another one.
  defp forget_last_step, do: Repo.update_all(TotpDevice, set: [last_step: 0])

  describe "sign-up" do
    test "only the first account is an admin", %{conn: conn} do
      assert %{"admin" => true, "username" => "alice"} = register(conn, "alice")
      assert %{"admin" => false} = register(conn, "bob")
    end

    test "creates no account until the code is confirmed", %{conn: conn} do
      body = %{email: "a@example.com", username: "alice", password: @password}
      {202, %{"registration_id" => id}} = api(conn, :post, "/registrations", body)
      code = emailed_code("a@example.com")

      assert {401, "invalid_credentials"} =
               conn
               |> api(:post, "/sessions", %{email: "a@example.com", password: @password})
               |> error_code()

      wrong = if code == "00000000", do: "00000001", else: "00000000"

      for _ <- 1..5 do
        assert {422, "invalid_code"} =
                 conn
                 |> api(:post, "/registrations/confirm", %{registration_id: id, code: wrong})
                 |> error_code()
      end

      # Out of tries, so even the right code is refused.
      assert {422, "invalid_code"} =
               conn
               |> api(:post, "/registrations/confirm", %{registration_id: id, code: code})
               |> error_code()

      refute Repo.exists?(User)
    end

    test "a taken email looks like a new one, and its owner is told", %{conn: conn} do
      register(conn, "alice")
      body = %{email: "ALICE@example.com", username: "other", password: @password}
      assert {202, %{"registration_id" => id}} = api(conn, :post, "/registrations", body)
      assert_receive {:email, %{subject: "You already have a ParlorChat account"}}

      assert {422, "invalid_code"} =
               conn
               |> api(:post, "/registrations/confirm", %{registration_id: id, code: "12345678"})
               |> error_code()
    end

    test "someone else's sign-up for the same email can't set the password", %{conn: conn} do
      attack = %{email: "v@example.com", username: "attacker", password: "attacker password"}
      {202, %{"registration_id" => attack_id}} = api(conn, :post, "/registrations", attack)
      attack_code = emailed_code("v@example.com")

      real = %{email: "v@example.com", username: "victim", password: @password}
      {202, %{"registration_id" => id}} = api(conn, :post, "/registrations", real)
      code = emailed_code("v@example.com")

      assert {201, %{"user" => %{"username" => "victim"}}} =
               api(conn, :post, "/registrations/confirm", %{registration_id: id, code: code})

      assert {422, "invalid_code"} =
               conn
               |> api(:post, "/registrations/confirm", %{
                 registration_id: attack_id,
                 code: attack_code
               })
               |> error_code()
    end

    test "reports bad fields, and ignores ones it shouldn't accept", %{conn: conn} do
      register(conn, "alice")

      bad = %{email: "no", username: "alice", password: "short"}
      assert {422, %{"error" => %{"fields" => fields}}} = api(conn, :post, "/registrations", bad)
      assert fields |> Map.keys() |> Enum.sort() == ["email", "password", "username"]

      wrong_types = %{email: %{a: 1}, username: [1], password: 5}

      assert {422, "invalid_fields"} =
               conn |> api(:post, "/registrations", wrong_types) |> error_code()

      sneaky = %{email: "e@example.com", username: "eve", password: @password, admin: true}
      {202, %{"registration_id" => id}} = api(conn, :post, "/registrations", sneaky)
      body = %{registration_id: id, code: emailed_code("e@example.com")}

      assert {201, %{"user" => %{"admin" => false}}} =
               api(conn, :post, "/registrations/confirm", body)
    end
  end

  describe "sessions" do
    test "log in, use the token, log out", %{conn: conn} do
      register(conn, "alice")
      token = token(conn, "alice")

      assert {200, %{"user" => %{"username" => "alice", "totp_enabled" => false}}} =
               api(conn, :get, "/me", %{}, token)

      assert {204, nil} = api(conn, :delete, "/sessions/current", %{}, token)
      assert {401, "unauthorized"} = conn |> api(:get, "/me", %{}, token) |> error_code()
      assert {401, "unauthorized"} = conn |> api(:get, "/me") |> error_code()
    end

    test "expired sessions don't work", %{conn: conn} do
      register(conn, "alice")
      token = token(conn, "alice")
      Repo.update_all(Session, set: [expires_at: ~U[2020-01-01 00:00:00Z]])
      assert {401, "unauthorized"} = conn |> api(:get, "/me", %{}, token) |> error_code()
    end

    test "a wrong password and an unknown email look the same", %{conn: conn} do
      register(conn, "alice")
      assert login(conn, "alice", "wrong password") == login(conn, "nobody", "wrong password")

      assert {400, "invalid_request"} =
               conn |> api(:post, "/sessions", %{email: 1}) |> error_code()
    end

    test "logins are limited per account", %{conn: conn} do
      for _ <- 1..20, do: assert({401, _} = login(conn, "limited", "wrong password"))
      assert {429, "rate_limited"} = conn |> login("limited") |> error_code()
    end

    test "open endpoints are limited per address", %{conn: conn} do
      for _ <- 1..100, do: assert({400, _} = api(conn, :post, "/sessions"))
      assert {429, "rate_limited"} = conn |> api(:post, "/sessions") |> error_code()
    end
  end

  describe "a login that finishes after the rules changed" do
    setup %{conn: conn} do
      register(conn, "alice")
      {:ok, user} = Password.authenticate("alice@example.com", @password)
      %{user: user}
    end

    test "fails if all sessions were revoked meanwhile", %{user: user} do
      Sessions.revoke_all(user)
      assert {:error, :login_expired} = Login.start(user)
      refute Repo.exists?(Session)
    end
  end

  describe "password reset" do
    test "sets the password, ends sessions, and works once", %{conn: conn} do
      register(conn, "alice")
      token = token(conn, "alice")

      {202, %{"reset_id" => id}} =
        api(conn, :post, "/password-resets", %{email: "alice@example.com"})

      body = %{reset_id: id, code: emailed_code("alice@example.com"), password: "a new password"}

      assert {204, nil} = api(conn, :post, "/password-resets/confirm", body)

      assert {422, "invalid_code"} =
               conn |> api(:post, "/password-resets/confirm", body) |> error_code()

      assert {401, "unauthorized"} = conn |> api(:get, "/me", %{}, token) |> error_code()
      assert {401, _} = login(conn, "alice")
      assert {201, _} = login(conn, "alice", "a new password")
    end

    test "an unknown email gets the same answer and no email", %{conn: conn} do
      assert {202, %{"reset_id" => id}} =
               api(conn, :post, "/password-resets", %{email: "nobody@example.com"})

      assert {:ok, _} = Ecto.UUID.cast(id)
      refute_receive {:email, _}, 50
    end

    test "a reset code can't be used as another kind of code", %{conn: conn} do
      register(conn, "alice")

      {202, %{"reset_id" => id}} =
        api(conn, :post, "/password-resets", %{email: "alice@example.com"})

      body = %{registration_id: id, code: emailed_code("alice@example.com")}

      assert {422, "invalid_code"} =
               conn |> api(:post, "/registrations/confirm", body) |> error_code()
    end
  end

  describe "authenticator app" do
    test "is asked for at login, and each code works once", %{conn: conn} do
      register(conn, "alice")
      {secret, _} = enable_totp(conn, token(conn, "alice"))
      code = NimbleTOTP.verification_code(secret)

      assert {200, %{"mfa_required" => true, "method" => "totp", "mfa_token" => mfa} = body} =
               login(conn, "alice")

      refute Map.has_key?(body, "token")

      # Already used to turn it on.
      assert {422, "invalid_code"} =
               conn |> api(:post, "/sessions/mfa", %{mfa_token: mfa, code: code}) |> error_code()

      forget_last_step()
      body = %{mfa_token: mfa, code: NimbleTOTP.verification_code(secret)}
      assert {201, %{"token" => token}} = api(conn, :post, "/sessions/mfa", body)
      assert {200, %{"user" => %{"totp_enabled" => true}}} = api(conn, :get, "/me", %{}, token)
    end

    test "recovery codes work once each", %{conn: conn} do
      register(conn, "alice")
      {_, [recovery | _] = codes} = enable_totp(conn, token(conn, "alice"))
      assert length(Enum.uniq(codes)) == 10

      {200, %{"mfa_token" => mfa}} = login(conn, "alice")
      body = %{mfa_token: mfa, code: String.upcase(recovery)}
      assert {201, _} = api(conn, :post, "/sessions/mfa", body)
      assert {422, "invalid_code"} = conn |> api(:post, "/sessions/mfa", body) |> error_code()
    end

    test "guesses are limited per user", %{conn: conn} do
      register(conn, "alice")
      enable_totp(conn, token(conn, "alice"))
      {200, %{"mfa_token" => mfa}} = login(conn, "alice")
      body = %{mfa_token: mfa, code: "not it"}
      # Turning it on counted as one.
      for _ <- 1..9, do: assert({422, _} = api(conn, :post, "/sessions/mfa", body))
      assert {429, "rate_limited"} = conn |> api(:post, "/sessions/mfa", body) |> error_code()
    end

    test "survives a password reset, which also voids half-finished logins", %{conn: conn} do
      register(conn, "alice")
      {secret, _} = enable_totp(conn, token(conn, "alice"))
      {200, %{"mfa_token" => old_mfa}} = login(conn, "alice")

      {202, %{"reset_id" => id}} =
        api(conn, :post, "/password-resets", %{email: "alice@example.com"})

      body = %{reset_id: id, code: emailed_code("alice@example.com"), password: "a new password"}
      {204, nil} = api(conn, :post, "/password-resets/confirm", body)

      assert {200, %{"method" => "totp"}} = login(conn, "alice", "a new password")
      forget_last_step()
      body = %{mfa_token: old_mfa, code: NimbleTOTP.verification_code(secret)}

      assert {401, "login_expired"} =
               conn |> api(:post, "/sessions/mfa", body) |> error_code()
    end

    test "needs the password to set up, and password plus code to turn off", %{conn: conn} do
      register(conn, "alice")
      token = token(conn, "alice")

      assert {401, "invalid_credentials"} =
               conn |> api(:post, "/me/totp", %{password: "nope"}, token) |> error_code()

      {secret, _} = enable_totp(conn, token)

      assert {409, "totp_already_enabled"} =
               conn |> api(:post, "/me/totp", %{password: @password}, token) |> error_code()

      body = %{password: @password, code: "000"}
      assert {422, _} = api(conn, :post, "/me/totp/disable", body, token)

      forget_last_step()
      body = %{password: @password, code: NimbleTOTP.verification_code(secret)}
      assert {204, nil} = api(conn, :post, "/me/totp/disable", body, token)
      assert {201, _} = login(conn, "alice")
    end

    test "the secret is encrypted in the database", %{conn: conn} do
      register(conn, "alice")
      {secret, _} = enable_totp(conn, token(conn, "alice"))
      refute Repo.one!(TotpDevice).secret =~ secret
    end
  end

  describe "requiring MFA for the server" do
    test "only an admin can change it", %{conn: conn} do
      register(conn, "alice")
      register(conn, "bob")
      bob = token(conn, "bob")

      assert {403, "forbidden"} =
               conn |> api(:patch, "/settings", %{mfa_required: true}, bob) |> error_code()

      assert {200, %{"settings" => %{"mfa_required" => false}}} =
               api(conn, :get, "/settings", %{}, bob)

      assert {422, "invalid_fields"} =
               conn
               |> api(:patch, "/settings", %{mfa_required: nil}, token(conn, "alice"))
               |> error_code()
    end

    test "ends sessions without MFA, then emails a code at login", %{conn: conn} do
      register(conn, "alice")
      register(conn, "bob")
      alice = token(conn, "alice")
      bob = token(conn, "bob")

      assert {200, %{"settings" => %{"mfa_required" => true}}} =
               api(conn, :patch, "/settings", %{mfa_required: true}, alice)

      assert {200, _} = api(conn, :get, "/me", %{}, alice)
      assert {401, _} = api(conn, :get, "/me", %{}, bob)

      assert {200, %{"method" => "email", "mfa_token" => mfa}} = login(conn, "bob")
      body = %{mfa_token: mfa, code: emailed_code("bob@example.com")}
      assert {201, %{"token" => token}} = api(conn, :post, "/sessions/mfa", body)
      assert {200, _} = api(conn, :get, "/me", %{}, token)
      assert {422, "invalid_code"} = conn |> api(:post, "/sessions/mfa", body) |> error_code()
      refute Repo.exists?(from c in EmailCode, where: c.purpose == "login")
    end

    test "an emailed code is refused once an authenticator app is on", %{conn: conn} do
      register(conn, "alice")
      token = token(conn, "alice")
      {200, _} = api(conn, :patch, "/settings", %{mfa_required: true}, token)
      {200, %{"method" => "email", "mfa_token" => mfa}} = login(conn, "alice")
      enable_totp(conn, token)
      body = %{mfa_token: mfa, code: emailed_code("alice@example.com")}

      assert {401, "login_expired"} =
               conn |> api(:post, "/sessions/mfa", body) |> error_code()
    end
  end
end
