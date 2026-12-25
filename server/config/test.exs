import Config

# Configure your database
#
# The MIX_TEST_PARTITION environment variable can be used
# to provide built-in test partitioning in CI environment.
# Run `mix help test` for more information.
config :parlor_chat, ParlorChat.Repo,
  database: Path.expand("../parlor_chat_test.db", __DIR__),
  pool_size: 5,
  pool: Ecto.Adapters.SQL.Sandbox

# We don't run a server during test. If one is required,
# you can enable the server option below.
config :parlor_chat, ParlorChatWeb.Endpoint,
  http: [ip: {127, 0, 0, 1}, port: 4002],
  secret_key_base: "aEZqGt1lFIp2Y/aTrqIOaWTR+bqSHXxV9G9YAt29deAyWFCcazOpjtQ0Tfk/h5Ku",
  server: false

# In test we don't send emails
config :parlor_chat, ParlorChat.Mailer, adapter: Swoosh.Adapters.Test

# Disable swoosh api client as it is only required for production adapters
config :swoosh, :api_client, false

# Print only warnings and errors during test
config :logger, level: :warning

# Initialize plugs at runtime for faster test compilation
config :phoenix, :plug_init_mode, :runtime

# Sort query params output of verified routes for robust url comparisons
config :phoenix,
  sort_verified_routes_query_params: true

config :parlor_chat,
       :secret_key,
       "aEZqGt1lFIp2Y/aTrqIOaWTR+bqSHXxV9G9YAt29deAyWFCcazOpjtQ0Tfk/h5Ku"

# Weak on purpose, so tests are fast
config :pbkdf2_elixir, rounds: 1
