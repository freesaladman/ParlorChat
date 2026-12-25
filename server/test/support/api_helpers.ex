defmodule ParlorChatWeb.ApiHelpers do
  @moduledoc "Calls the API the way a client does, and gets test users signed up and in."

  import ExUnit.Assertions
  import Phoenix.ConnTest
  import Plug.Conn

  @endpoint ParlorChatWeb.Endpoint

  @password "correct horse battery"

  def password, do: @password

  def api(conn, method, path, body \\ %{}, token \\ nil) do
    conn = put_req_header(conn, "content-type", "application/json")
    conn = if token, do: put_req_header(conn, "authorization", "Bearer " <> token), else: conn
    conn = dispatch(conn, @endpoint, method, "/api/v1" <> path, Jason.encode!(body))
    {conn.status, if(conn.resp_body == "", do: nil, else: Jason.decode!(conn.resp_body))}
  end

  def error_code({status, %{"error" => %{"code" => code}}}), do: {status, code}

  def emailed_code(to) do
    assert_receive {:email, %{to: [{_, ^to}], text_body: body}}
    [code] = Regex.run(~r/\b\d{8}\b/, body)
    code
  end

  def register(conn, name) do
    email = "#{name}@example.com"
    body = %{email: email, username: name, password: @password}
    {202, %{"registration_id" => id}} = api(conn, :post, "/registrations", body)
    body = %{registration_id: id, code: emailed_code(email)}
    {201, %{"user" => user}} = api(conn, :post, "/registrations/confirm", body)
    user
  end

  def login(conn, name, password \\ @password),
    do: api(conn, :post, "/sessions", %{email: "#{name}@example.com", password: password})

  def token(conn, name) do
    {201, %{"token" => token}} = login(conn, name)
    token
  end

  def enable_totp(conn, token) do
    {200, %{"secret" => secret}} = api(conn, :post, "/me/totp", %{password: @password}, token)
    secret = Base.decode32!(secret, padding: false)
    body = %{code: NimbleTOTP.verification_code(secret)}
    {200, %{"recovery_codes" => codes}} = api(conn, :post, "/me/totp/confirm", body, token)
    {secret, codes}
  end
end
