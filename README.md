# ParlorChat

A simple, open source alternative to Discord for groups of friends. Run your own server, use the client or build your own app on top of it.

> **Status: early.** Only a small part of the backend exists. It is not safe to put on the public internet yet.

## Goals

- **Self-hosted:** an open source server and client that people download and set up themselves.
- **Headless server:** everything goes through a documented public API, so anyone can build their own app on it. The official client gets no private endpoints.
- **Modular:** each major part has a working default that can be swapped out.
- **Real accounts:** email authentication with MFA by default, replaceable with another login system.
- **Chat, voice and video:** text chat, voice channels, and video and screen sharing at selectable quality.
- **Extensible:** plugins, bots, and an MCP server so AI tools can work with a ParlorChat server and help build on it.

Running a hosted service, billing and user limits are out of scope for this repo.

## What works today

| Area | State |
| --- | --- |
| Create a room, sign in with an alias and room key | Works, placeholder until real accounts |
| Send and store messages | Works |
| Deliver messages by webhook | Works, no retries |
| Voice | Accepts a WebSocket, discards the audio |
| Attachments | Metadata only, no upload |
| Client, email auth, MFA, video, screen sharing, plugins, bots, MCP server | Not started |

## Run it

Needs the .NET 10 SDK.

```
dotnet run --project ParlorChat.Api --launch-profile http
```

Swagger UI is at http://localhost:5286/swagger, and `ParlorChat.Api/ParlorChat.Api.http` has sample requests. Data goes in `parlor-chat.db` (SQLite). The schema is created on first run with no migrations, so delete that file after changing a model.

The Docker setup has not been tested.
