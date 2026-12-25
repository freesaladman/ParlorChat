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

## Limits

Emailed codes last 15 minutes and allow 5 tries. Requests that don't need login are limited per address, and logins, codes and emails per account. Going over returns 429.
