defmodule ParlorChatWeb.Router do
  use ParlorChatWeb, :router

  pipeline :api do
    plug :accepts, ["json"]
  end

  scope "/api", ParlorChatWeb do
    pipe_through :api

    get "/health", HealthController, :show
  end

  # Enable Swoosh mailbox preview in development
  if Application.compile_env(:parlor_chat, :dev_routes) do
    scope "/dev" do
      pipe_through [:fetch_session, :protect_from_forgery]

      forward "/mailbox", Plug.Swoosh.MailboxPreview
    end
  end
end
