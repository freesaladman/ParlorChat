# API

JSON over HTTP, under `/api/v1`. Send `Authorization: Bearer <token>` where a login is needed. People get a token by logging in; bots use the token an admin gave them.

Errors always look like this, sometimes with `fields` listing what's wrong with each input:

```json
{ "error": { "code": "invalid_code", "message": "The code is wrong or has expired." } }
```

Rely on `code`; `message` may change.

## Sign up

| Request | Body | Response |
| --- | --- | --- |
| `POST /registrations` | `email`, `username`, `password` | 202 `registration_id`, and a code by email |
| `POST /registrations/confirm` | `registration_id`, `code` | 201 `user` |

Passwords need at least 10 characters. `POST /registrations` answers the same way when the email already has an account; its owner is told by email. Confirming doesn't log in.

## Log in and out

| Request | Body | Response |
| --- | --- | --- |
| `POST /sessions` | `email`, `password` | 201 `token`, `user`, or 200 with an MFA challenge |
| `POST /sessions/mfa` | `mfa_token`, `code` | 201 `token`, `user` |
| `DELETE /sessions/current` | | 204. Needs login. |

An MFA challenge is `{ "mfa_required": true, "method": "totp", "mfa_token": "..." }`. With `totp`, `code` is from the authenticator app or is a recovery code. With `email`, a code was just emailed. Sessions last 60 days.

## Reset a password

| Request | Body | Response |
| --- | --- | --- |
| `POST /password-resets` | `email` | 202 `reset_id`, and a code by email if the account exists |
| `POST /password-resets/confirm` | `reset_id`, `code`, `password` | 204. Ends all the user's sessions. |

## Your account

All need login. Bots can only use `GET /me`.

| Request | Body | Response |
| --- | --- | --- |
| `GET /me` | | 200 `user` |
| `POST /me/totp` | `password` | 200 `secret`, `otpauth_uri` (show it as a QR code) |
| `POST /me/totp/confirm` | `code` | 200 `recovery_codes`, shown only this once |
| `POST /me/totp/disable` | `password`, `code` | 204 |

## Server settings

| Request | Body | Response |
| --- | --- | --- |
| `GET /settings` | | 200 `settings`. Needs login. |
| `PATCH /settings` | `mfa_required` | 200 `settings`. Needs an admin. |

Turning on `mfa_required` ends every session that was started without MFA, except the admin's own.

## Bots

All need an admin.

| Request | Body | Response |
| --- | --- | --- |
| `GET /bots` | | 200 `bots` |
| `POST /bots` | `username` | 201 `bot`, `token`, shown only this once |
| `POST /bots/:id/token` | | 200 `token`. The old one stops working. |
| `DELETE /bots/:id` | | 204 |

A bot is a user with `bot: true` and no email. Its token doesn't expire, and requiring MFA for the server doesn't affect it. Bots can't be admins.

## Users

| Request | Body | Response |
| --- | --- | --- |
| `GET /users` | | 200 `users`: everyone on the server, people and bots. Needs login. |

Other users look like `{ "id", "username", "admin", "bot" }`. Emails are only ever shown to their owner.

## Groups

A group gives its members permissions. Admins have every permission without being in one.

| Permission | Lets a member |
| --- | --- |
| `manage_channels` | Create channels, and change the ones they can see |
| `manage_messages` | Delete other people's messages in channels they can read |

| Request | Body | Response |
| --- | --- | --- |
| `GET /groups` | | 200 `groups`, each with its `members`. Needs login. |
| `POST /groups` | `name`, optionally the permissions | 201 `group`. Needs an admin. |
| `PATCH /groups/:id` | `name` or permissions | 200 `group`. Needs an admin. |
| `DELETE /groups/:id` | | 204. Needs an admin. |
| `PUT /groups/:id/members/:user_id` | | 204. Needs an admin. |
| `DELETE /groups/:id/members/:user_id` | | 204. Needs an admin. |

## Channels

A channel is public, so everyone on the server can read it, or private, so only the people and groups it lists can. All need login.

A channel looks like `{ "id", "name", "private", "member" }`. `member` says whether you can read it. Admins also see private channels they can't read (`member: false`), so they can manage them or add themselves. For everyone else, a channel they can't see answers 404, the same as one that doesn't exist.

| Request | Body | Response |
| --- | --- | --- |
| `GET /channels` | | 200 `channels`, the ones you can see |
| `POST /channels` | `name`, optionally `private` | 201 `channel` |
| `PATCH /channels/:id` | `name` or `private` | 200 `channel` |
| `DELETE /channels/:id` | | 204. Deletes its messages too. |
| `GET /channels/:id/access` | | 200 `users` and `groups` (with their `members`) that it lists |
| `PUT /channels/:id/users/:user_id` | | 204 |
| `DELETE /channels/:id/users/:user_id` | | 204 |
| `PUT /channels/:id/groups/:group_id` | | 204 |
| `DELETE /channels/:id/groups/:group_id` | | 204 |

Everything that changes a channel needs `manage_channels` (or an admin). Names are 1 to 32 letters, numbers, dashes or underscores, and unique. Whoever makes a channel private is added to it. The lists only matter while a channel is private.

## Messages

All need login and a channel you can read; otherwise they answer 404.

A message looks like `{ "id", "channel_id", "author", "content", "created_at", "edited_at" }`. `id` is a number that only goes up. `author` is a user, or null once their account is deleted.

| Request | Body | Response |
| --- | --- | --- |
| `GET /channels/:channel_id/messages` | | 200 `messages`, `has_more` |
| `POST /channels/:channel_id/messages` | `content` | 201 `message` |
| `PATCH /channels/:channel_id/messages/:id` | `content` | 200 `message`. Your own only. |
| `DELETE /channels/:channel_id/messages/:id` | | 204. Your own, or with `manage_messages`. |

`content` is up to 4000 characters. History is returned oldest first: by default the newest 50 messages. Query parameters:

| Parameter | Meaning |
| --- | --- |
| `limit` | How many, up to 100 |
| `before` | A message id: the messages just older than it |
| `after` | A message id: the messages just newer than it, for catching up |

`has_more` says whether there are more in the direction you asked. Use only one of `before` and `after`.

## Live updates

New messages and channel changes are pushed over a websocket, using [Phoenix Channels](https://hexdocs.pm/phoenix/channels.html). JavaScript and several other languages have client libraries. Writing your own is short too.

The socket is at `/api/v1/socket`. Pass the same token as for the REST API, never in the URL. With the official JavaScript client:

```js
const socket = new Socket("/api/v1/socket", { authToken: token })
socket.connect()
const events = socket.channel("events")
events.join().receive("ok", ({ channels }) => {})
events.on("message_created", ({ message }) => {})
```

Without a library:

1. Open `ws://host/api/v1/socket/websocket?vsn=2.0.0` (`wss` over TLS), offering two subprotocols: `phoenix` and `base64url.bearer.phx.<token>`, where `<token>` is your token in base64 without the `=` padding. The handshake fails with 403 if the token is no good.
2. Every frame is a JSON array, `[join_ref, ref, topic, event, payload]`. Join with `["1", "1", "events", "phx_join", {}]`. The answer is `["1", "1", "events", "phx_reply", {"status": "ok", "response": {"channels": [...]}}]`.
3. Send `[null, "2", "phoenix", "heartbeat", {}]` every 30 seconds, with a new `ref` each time, or the server closes the socket.

There is one topic, `events`. It carries everything you are allowed to see, so there is nothing to join per channel. The join answer lists your channels, as `GET /channels` does.

| Event | Payload |
| --- | --- |
| `message_created` | `message` |
| `message_updated` | `message` |
| `message_deleted` | `id`, `channel_id` |
| `channel_created` | `channel`: one you can now see, new or not |
| `channel_updated` | `channel`: its name, `private` or `member` changed |
| `channel_deleted` | `id`: it was deleted, or you can no longer see it |

You only send `phx_join`, `phx_leave` and heartbeats; everything else goes through the REST API. When your token stops working (logout, password reset, a new bot token), the server sends `phx_close` in place of the next event and you get nothing more. Events missed while disconnected aren't resent: after joining, catch up with `GET /channels/:channel_id/messages?after=<last id you have>`. That doesn't show edits or deletes, so reload the history if you need those.

## Limits

Emailed codes last 15 minutes and allow 5 tries. Requests that don't need login are limited per address, and logins, codes and emails per account. Each account can send or edit 600 messages per 15 minutes. Going over returns 429.
