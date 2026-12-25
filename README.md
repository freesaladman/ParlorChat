# ParlorChat

A simple, open source alternative to Discord for groups of friends. Run your own server, use the client or build your own app on top of it.

> **Status: just started.** You can create accounts and chat over the API, but there is no client yet.

## Goals

- **Self-hosted:** an open source server and client that people download and set up themselves.
- **Headless server:** everything goes through a documented public API, so anyone can build their own app on it. The official client gets no private endpoints.
- **Modular:** each major part has a working default that can be swapped out.
- **Real accounts:** email authentication with MFA by default, replaceable with another login system.
- **Chat, voice and video:** text chat, voice channels, and video and screen sharing at selectable quality.
- **Extensible:** plugins, bots, and an MCP server so AI tools can work with a ParlorChat server and help build on it.

Running a hosted service, billing and user limits are out of scope for this repo.

## What works today

- Accounts: sign-up with an emailed code, login, password reset, and optional MFA with an authenticator app. An admin can require MFA for the whole server.
- Bots: an admin can create bot accounts, which use the API with their own token.
- Groups: an admin can make permission groups and put people and bots in them.
- Channels and text messages: public or private channels, with editing, deleting and history.
- Live updates: connected clients see new messages and channel changes right away, over a websocket.

See [server/API.md](server/API.md) for the endpoints.

An earlier .NET prototype is in the git history (commit `08fea62`).

## Run it

Needs Elixir 1.20 and Erlang/OTP 28.

```
cd server
mix setup
mix phx.server
```

Then open http://localhost:4000/api/health. In development, emails such as sign-up codes show up at http://localhost:4000/dev/mailbox instead of being sent.

The first person to finish signing up becomes the server's admin, so do that before sharing the address.

## Production settings

Set these environment variables:

| Name | Needed | Meaning |
| --- | --- | --- |
| `SECRET_KEY_BASE` | Yes | Long random secret, from `mix phx.gen.secret`. Changing it logs everyone out and breaks their authenticator apps and recovery codes. |
| `DATABASE_PATH` | Yes | Where the SQLite file goes |
| `PHX_HOST` | Yes | The server's public host name |
| `SMTP_HOST`, `MAIL_FROM` | Yes | Mail server, and the address emails come from |
| `SMTP_USERNAME`, `SMTP_PASSWORD` | If your mail server needs a login | Set both or neither |
| `SMTP_PORT` | No | Default 587. Use 465 for TLS from the start. |
| `SMTP_TLS` | No | `never` turns off encryption, for a mail server on the same machine |
| `TRUST_PROXY` | Behind a reverse proxy | `true` reads client addresses from the proxy. Leave it unset otherwise, or people can dodge rate limits. |
