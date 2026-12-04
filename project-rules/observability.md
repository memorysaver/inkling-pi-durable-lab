---
id: R-observability
applies_to: {}
enforced_by:
  - kind: prose
---
# Observability

## Default

You can only fix what you can see. Every running service:

- Writes structured logs (one JSON object per event) with a request ID, route, status, duration and error message. Logs never contain secrets, tokens or personal data beyond what is needed to find a request.
- Exposes a health endpoint such as `/healthz` that returns success only when the service can do its main work.
- Has one place to look first: a dashboard or log view with error rate and request volume.
- Alerts a person when the health check fails or errors rise sharply; the alert says which environment and links to the logs.

## With Vite+, alchemy and Cloudflare

Better-T-Stack's `evlog` addon adds structured request logging to the server. Turn on Workers Logs for each Worker (the `observability` setting in its Wrangler configuration, or the matching alchemy Worker option) so logs are kept and searchable; use `wrangler tail` for live logs. The production smoke check from `environments.md` calls the health path the server serves and doubles as the gate check.

## Decide

- **Retention and cost.** How long logs are kept and what is sampled.
- **Tracing and metrics.** Whether to add traces or a metrics service when logs are not enough.
- **Alert channel.** Where alerts go (email, chat, pager) and who receives them.

## Enforced by

- A health check in the active configuration, as `environments.md` shows, when adopted.
- Nothing checks logging content automatically; review logs for secrets and personal data when adding fields.
