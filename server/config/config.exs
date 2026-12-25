# This file is responsible for configuring your application
# and its dependencies with the aid of the Config module.
#
# This configuration file is loaded before any dependency and
# is restricted to this project.

# General application configuration
import Config

config :parlor_chat,
  ecto_repos: [ParlorChat.Repo],
  generators: [timestamp_type: :utc_datetime, binary_id: true]

# Configure the endpoint
config :parlor_chat, ParlorChatWeb.Endpoint,
  url: [host: "localhost"],
  adapter: Bandit.PhoenixAdapter,
  render_errors: [
    formats: [json: ParlorChatWeb.ErrorJSON],
    layout: false
  ],
  pubsub_server: ParlorChat.PubSub,
  live_view: [signing_salt: "nXXHzmUZ"]

# Configure the mailer
#
# By default it uses the "Local" adapter which stores the emails
# locally. You can see the emails in your browser, at "/dev/mailbox".
#
# For production it's recommended to configure a different adapter
# at the `config/runtime.exs`.
config :parlor_chat, ParlorChat.Mailer, adapter: Swoosh.Adapters.Local
config :parlor_chat, :mail_from, "parlorchat@localhost"

# SQLite allows one writer at a time. Taking the lock up front makes a second
# writer wait instead of failing halfway through.
config :parlor_chat, ParlorChat.Repo, default_transaction_mode: :immediate

config :pbkdf2_elixir, rounds: 210_000

# Configure Elixir's Logger
config :logger, :default_formatter,
  format: "$time $metadata[$level] $message\n",
  metadata: [:request_id]

# Use Jason for JSON parsing in Phoenix
config :phoenix, :json_library, Jason

# Keep these out of the logs
config :phoenix, :filter_parameters, ["password", "token", "code"]

# Import environment specific config. This must remain at the bottom
# of this file so it overrides the configuration defined above.
import_config "#{config_env()}.exs"
