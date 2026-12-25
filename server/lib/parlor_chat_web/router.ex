defmodule ParlorChatWeb.Router do
  use ParlorChatWeb, :router

  alias ParlorChatWeb.Plugs.{Auth, IpRateLimit}

  pipeline :api do
    plug :accepts, ["json"]
  end

  pipeline :open do
    plug IpRateLimit
  end

  pipeline :user do
    plug Auth, :user
  end

  pipeline :person do
    plug Auth, :person
  end

  pipeline :admin do
    plug Auth, :admin
  end

  scope "/api", ParlorChatWeb do
    pipe_through :api

    get "/health", HealthController, :show
  end

  scope "/api/v1", ParlorChatWeb do
    pipe_through [:api, :open]

    post "/registrations", RegistrationController, :create
    post "/registrations/confirm", RegistrationController, :confirm
    post "/password-resets", PasswordResetController, :create
    post "/password-resets/confirm", PasswordResetController, :confirm
    post "/sessions", SessionController, :create
    post "/sessions/mfa", SessionController, :complete_mfa
  end

  scope "/api/v1", ParlorChatWeb do
    pipe_through [:api, :user]

    get "/me", MeController, :show
    get "/settings", SettingsController, :show
  end

  scope "/api/v1", ParlorChatWeb do
    pipe_through [:api, :user, :person]

    delete "/sessions/current", SessionController, :delete
    post "/me/totp", MeController, :start_totp
    post "/me/totp/confirm", MeController, :confirm_totp
    post "/me/totp/disable", MeController, :disable_totp
  end

  scope "/api/v1", ParlorChatWeb do
    pipe_through [:api, :user, :admin]

    patch "/settings", SettingsController, :update
    get "/bots", BotController, :index
    post "/bots", BotController, :create
    post "/bots/:id/token", BotController, :replace_token
    delete "/bots/:id", BotController, :delete
  end

  # Enable Swoosh mailbox preview in development
  if Application.compile_env(:parlor_chat, :dev_routes) do
    scope "/dev" do
      pipe_through [:fetch_session, :protect_from_forgery]

      forward "/mailbox", Plug.Swoosh.MailboxPreview
    end
  end
end
