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

- The self-hosted server must work fully without any ParlorChat-run service.
- Self-hosted and hosted run the same server code. Hosted-only concerns (billing, user limits, load balancing) stay separate from core chat code.
- A group is the unit of hosting: load balancing and the free user limit are both per group.
- Prefer designs plugins and bots can hook into, but don't build extension points before something uses them.

## Known gaps

Fix these before any public deployment:

- Auth is a placeholder. Anyone with the room key can sign in under any alias, including one already in use. Email accounts with MFA replace it.
- The server posts to any `webhookUrl` a caller supplies (SSRF).
- Tokens and room keys are stored in plain text, tokens never expire, and some are passed in URLs.

## Undecided

Ask David before building anything that depends on these:

- Realtime delivery to clients (webhooks can't reach browsers or phones)
- Voice, video and screen share media stack
- Client platforms and framework
- Whether accounts are per server or shared across servers
- License
- Free user limit and pricing
- Database for hosted servers
