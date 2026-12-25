# ParlorChat

A simple, open source alternative to Discord for groups of friends. Download the client and server and run your own, or use a hosted server.

> **Status: early.** Only a small part of the backend exists. It is not safe to put on the public internet yet.

## Goals

- **Self-hosted first:** open source clients and servers that people can download and set up themselves.
- **Real accounts:** built-in email authentication with MFA.
- **Chat, voice and video:** text chat, voice channels, and video and screen sharing at selectable quality.
- **Hosted option:** official servers that load balance across groups. Free up to a set number of users per group, paid above that.
- **Extensible:** a plugin system and a bot system.

## What works today

| Area | State |
| --- | --- |
| Create a room, sign in with an alias and room key | Works, placeholder until real accounts |
| Send and store messages | Works |
| Deliver messages by webhook | Works, no retries |
| Voice | Accepts a WebSocket, discards the audio |
| Attachments | Metadata only, no upload |
| Clients, email auth, MFA, video, screen sharing, plugins, bots, hosting, billing | Not started |

## Run it

Needs the .NET 10 SDK.

```
dotnet run --project ParlorChat.Api --launch-profile http
```

Swagger UI is at http://localhost:5286/swagger, and `ParlorChat.Api/ParlorChat.Api.http` has sample requests. Data goes in `parlor-chat.db` (SQLite). The schema is created on first run with no migrations, so delete that file after changing a model.

The Docker setup has not been tested.
