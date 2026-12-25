defmodule ParlorChat.Repo do
  use Ecto.Repo,
    otp_app: :parlor_chat,
    adapter: Ecto.Adapters.SQLite3
end
