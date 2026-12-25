# ParlorChat

Open source Discord alternative for friend groups. `README.md` has the goals and what works today; keep its "What works today" section current when a feature lands.

## Layout

- `server/`: the headless server, an Elixir and Phoenix JSON API. Read `server/AGENTS.md` before writing Elixir here.
  - `lib/parlor_chat/`: core logic and database access (Ecto, SQLite). Knows nothing about HTTP.
  - `lib/parlor_chat_web/`: routes, controllers and channels. Only calls into `ParlorChat`; no queries here.
- The client and the MCP server get their own top-level folders when they start.

## Commands

Run these in `server/`:

- First-time setup: `mix setup`
- Run: `mix phx.server`
- Test: `mix test`. Tests that touch the database must use `async: false`; SQLite allows one writer at a time.
- Before every commit: `mix precommit` (warnings as errors, format, tests)

## Product constraints

- One server is one group of friends: joining it shows you its channels, some of which can be private. There are no sub-servers. Permission groups (`ParlorChat.Groups`) give abilities and access to private channels.
- The server is headless. Anything the official client can do must be possible through the public API; no client-only endpoints.
- A self-hosted server must work fully without any service run by the ParlorChat project.
- Default auth is email with MFA. Core code only sees the authenticated user, never how they logged in.
- Bots, plugins and the MCP server go through the same permission checks as users.
- Hosted service, billing and user limits are out of scope. Don't add them or design around them.

## Accounts

- `ParlorChat.Accounts` has users and sessions and knows nothing about passwords.
- A bot is a `User` with `bot: true` and a token. Routes about logging in go behind the `:person` pipeline, and everything else must work for bots too.
- `ParlorChat.Auth` has the ways to log in. Each one produces a `User` and hands it to `Auth.Login`, which handles MFA and starts the session.
- Email codes are never accepted as the second factor for a user who has an authenticator app.
- Sessions are only created in `Auth.Login`, which rechecks the rules in the same transaction.
- Responses must not reveal whether an email has an account.
- Errors go through `FallbackController`. New routes get documented in `server/API.md`.

## Modules

Major parts (auth, storage, message delivery, media) have a default that works out of the box and can be swapped without changing the others:

1. Built-in options are picked in config (`config/runtime.exs`, from environment variables) and need only a restart.
2. External services connect through standard protocols, such as OpenID Connect for login and SMTP for email.
3. Bots and plugins are separate programs that use the public API and events, in any language.
4. Anything deeper is an Elixir behaviour with a new implementation, and needs a rebuild.

The database is the exception to rule 1: Ecto fixes the adapter at compile time, so SQLite and Postgres need separate builds.

## Undecided

Ask David before building anything that depends on these:

- Voice, video and screen share media stack
- What the MCP server exposes first
- Client platforms and framework
- License
