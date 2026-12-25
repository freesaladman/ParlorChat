# ParlorChat

A simple, open source alternative to Discord for groups of friends. Run your own server, use the client or build your own app on top of it.

> **Status: just started.** The server runs but has no chat features yet.

## Goals

- **Self-hosted:** an open source server and client that people download and set up themselves.
- **Headless server:** everything goes through a documented public API, so anyone can build their own app on it. The official client gets no private endpoints.
- **Modular:** each major part has a working default that can be swapped out.
- **Real accounts:** email authentication with MFA by default, replaceable with another login system.
- **Chat, voice and video:** text chat, voice channels, and video and screen sharing at selectable quality.
- **Extensible:** plugins, bots, and an MCP server so AI tools can work with a ParlorChat server and help build on it.

Running a hosted service, billing and user limits are out of scope for this repo.

## What works today

The server starts, connects to SQLite and answers `GET /api/health`. Everything under Goals is still to be built.

An earlier .NET prototype is in the git history (commit `08fea62`).

## Run it

Needs Elixir 1.20 and Erlang/OTP 28.

```
cd server
mix setup
mix phx.server
```

Then open http://localhost:4000/api/health.
