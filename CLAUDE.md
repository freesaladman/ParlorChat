# ParlorChat

Open source Discord alternative for friend groups. `README.md` has the goals and what works today; keep its status table current when a feature lands.

## Layout

- `ParlorChat.Api`: ASP.NET Core minimal API. One file per area in `Endpoints/`, registered in `MapEndpoints.cs`. `Program.cs` is only setup.
- `ParlorChat.Core`: service interfaces and request/response models. References no other project.
- `ParlorChat.Database`: EF Core (SQLite) context, entities and service implementations. Entities never leave this project; map them to Core models.

## Commands

- Build: `dotnet build ParlorChat.sln`. Keep it at zero warnings, including NuGet vulnerability warnings.
- Run: `dotnet run --project ParlorChat.Api --launch-profile http`
- There are no tests yet.

## Product constraints

- The server is headless. Anything the official client can do must be possible through the public API; no client-only endpoints.
- A self-hosted server must work fully without any service run by the ParlorChat project.
- Major parts (auth, storage, message delivery, media) sit behind interfaces in `ParlorChat.Core`, each with a default that works out of the box. Swapping one must not require changes to the others.
- Default auth is email with MFA. Core code only sees the authenticated user, never how they logged in.
- Bots, plugins and the MCP server go through the same permission checks as users.
- Hosted service, billing and user limits are out of scope. Don't add them or design around them.

## Known gaps

Fix these before any public deployment:

- Auth is a placeholder. Anyone with the room key can sign in under any alias, including one already in use. Email accounts with MFA replace it.
- The server posts to any `webhookUrl` a caller supplies (SSRF).
- Tokens and room keys are stored in plain text, tokens never expire, and some are passed in URLs.

## Undecided

Ask David before building anything that depends on these:

- Realtime delivery to clients (webhooks can't reach browsers or phones)
- Voice, video and screen share media stack
- How modules are swapped: chosen in code at build time, or loaded from a folder at run time
- What the MCP server exposes first
- Client platforms and framework
- License
