import Config

# config/runtime.exs is executed for all environments, including
# during releases. It is executed after compilation and before the
# system starts, so it is typically used to load production configuration
# and secrets from environment variables or elsewhere. Do not define
# any compile-time configuration in here, as it won't be applied.
# The block below contains prod specific runtime configuration.

# ## Using releases
#
# If you use `mix release`, you need to explicitly enable the server
# by passing the PHX_SERVER=true when you start it:
#
#     PHX_SERVER=true bin/parlor_chat start
#
# Alternatively, you can use `mix phx.gen.release` to generate a `bin/server`
# script that automatically sets the env var above.
if System.get_env("PHX_SERVER") do
  config :parlor_chat, ParlorChatWeb.Endpoint, server: true
end

config :parlor_chat, ParlorChatWeb.Endpoint,
  http: [port: String.to_integer(System.get_env("PORT", "4000"))]

if config_env() == :prod do
  database_path =
    System.get_env("DATABASE_PATH") ||
      raise """
      environment variable DATABASE_PATH is missing.
      For example: /etc/parlor_chat/parlor_chat.db
      """

  config :parlor_chat, ParlorChat.Repo,
    database: database_path,
    pool_size: String.to_integer(System.get_env("POOL_SIZE") || "5")

  # The secret key base is used to sign/encrypt cookies and other secrets.
  # A default value is used in config/dev.exs and config/test.exs but you
  # want to use a different value for prod and you most likely don't want
  # to check this value into version control, so we use an environment
  # variable instead.
  secret_key_base =
    System.get_env("SECRET_KEY_BASE") ||
      raise """
      environment variable SECRET_KEY_BASE is missing.
      You can generate one by calling: mix phx.gen.secret
      """

  config :parlor_chat, :secret_key, secret_key_base
  config :parlor_chat, :trust_proxy, System.get_env("TRUST_PROXY") == "true"

  host = System.get_env("PHX_HOST") || "example.com"

  config :parlor_chat, :dns_cluster_query, System.get_env("DNS_CLUSTER_QUERY")

  config :parlor_chat, ParlorChatWeb.Endpoint,
    url: [host: host, port: 443, scheme: "https"],
    http: [
      # All interfaces. The IPv6 address also accepts IPv4 on Linux and macOS, but
      # not on Windows, where Erlang can only listen on one of them.
      ip: if(match?({:win32, _}, :os.type()), do: {0, 0, 0, 0}, else: {0, 0, 0, 0, 0, 0, 0, 0})
    ],
    secret_key_base: secret_key_base

  # ## SSL Support
  #
  # To get SSL working, you will need to add the `https` key
  # to your endpoint configuration:
  #
  #     config :parlor_chat, ParlorChatWeb.Endpoint,
  #       https: [
  #         ...,
  #         port: 443,
  #         cipher_suite: :strong,
  #         keyfile: System.get_env("SOME_APP_SSL_KEY_PATH"),
  #         certfile: System.get_env("SOME_APP_SSL_CERT_PATH")
  #       ]
  #
  # The `cipher_suite` is set to `:strong` to support only the
  # latest and more secure SSL ciphers. This means old browsers
  # and clients may not be supported. You can set it to
  # `:compatible` for wider support.
  #
  # `:keyfile` and `:certfile` expect an absolute path to the key
  # and cert in disk or a relative path inside priv, for example
  # "priv/ssl/server.key". For all supported SSL configuration
  # options, see https://plug.hexdocs.pm/Plug.SSL.html#configure/1
  #
  # We also recommend setting `force_ssl` in your config/prod.exs,
  # ensuring no data is ever sent via http, always redirecting to https:
  #
  #     config :parlor_chat, ParlorChatWeb.Endpoint,
  #       force_ssl: [hsts: true]
  #
  # Check `Plug.SSL` for all available options in `force_ssl`.

  # ## Email
  #
  # Sign-up needs email, so the server won't start without an SMTP server.
  # Port 465 uses TLS from the start. Other ports upgrade with STARTTLS, and
  # refuse to send if they can't. SMTP_TLS=never turns that off for a mail
  # server on the same machine.
  smtp_host =
    System.get_env("SMTP_HOST") ||
      raise "environment variable SMTP_HOST is missing. Sign-up codes are sent by email."

  mail_from =
    System.get_env("MAIL_FROM") ||
      raise "environment variable MAIL_FROM is missing. For example: chat@example.com"

  smtp_port = String.to_integer(System.get_env("SMTP_PORT") || "587")
  smtp_username = System.get_env("SMTP_USERNAME")

  tls_options = [
    verify: :verify_peer,
    cacerts: :public_key.cacerts_get(),
    server_name_indication: String.to_charlist(smtp_host),
    customize_hostname_check: [
      match_fun: :public_key.pkix_verify_hostname_match_fun(:https)
    ],
    depth: 3
  ]

  config :parlor_chat, :mail_from, mail_from

  # Swoosh rejects nil for these, so leave them out when the server needs no login.
  smtp_login =
    if smtp_username,
      do: [username: smtp_username, password: System.fetch_env!("SMTP_PASSWORD"), auth: :always],
      else: [auth: :never]

  config :parlor_chat, ParlorChat.Mailer, smtp_login

  config :parlor_chat, ParlorChat.Mailer,
    adapter: Swoosh.Adapters.SMTP,
    relay: smtp_host,
    port: smtp_port,
    # Connect to this exact host, not to the domain's MX server.
    no_mx_lookups: true,
    ssl: smtp_port == 465,
    sockopts: if(smtp_port == 465, do: tls_options, else: []),
    tls: if(smtp_port == 465 or System.get_env("SMTP_TLS") == "never", do: :never, else: :always),
    tls_options: tls_options
end
