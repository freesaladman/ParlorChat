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
    get "/users", UserController, :index
    get "/groups", GroupController, :index

    # Channel permissions depend on the channel, so the contexts check them.
    get "/channels", ChannelController, :index
    post "/channels", ChannelController, :create
    patch "/channels/:id", ChannelController, :update
    delete "/channels/:id", ChannelController, :delete
    get "/channels/:id/access", ChannelController, :access
    put "/channels/:id/users/:user_id", ChannelController, :add_user
    delete "/channels/:id/users/:user_id", ChannelController, :remove_user
    put "/channels/:id/groups/:group_id", ChannelController, :add_group
    delete "/channels/:id/groups/:group_id", ChannelController, :remove_group

    get "/channels/:channel_id/messages", MessageController, :index
    post "/channels/:channel_id/messages", MessageController, :create
    patch "/channels/:channel_id/messages/:id", MessageController, :update
    delete "/channels/:channel_id/messages/:id", MessageController, :delete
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
    post "/groups", GroupController, :create
    patch "/groups/:id", GroupController, :update
    delete "/groups/:id", GroupController, :delete
    put "/groups/:id/members/:user_id", GroupController, :add_member
    delete "/groups/:id/members/:user_id", GroupController, :remove_member
  end

  # Enable Swoosh mailbox preview in development
  if Application.compile_env(:parlor_chat, :dev_routes) do
    scope "/dev" do
      pipe_through [:fetch_session, :protect_from_forgery]

      forward "/mailbox", Plug.Swoosh.MailboxPreview
    end
  end
end
