---
id: R-incidents
applies_to: {}
enforced_by:
  - kind: prose
---
# Incidents

## Default

An incident is anything that stops users from doing what the product promises, or puts their data at risk. Handle it in this order: make users safe, then understand, then fix.

1. Open an issue labelled `incident` with a severity: `sev1` all users or data at risk, `sev2` a main feature broken, `sev3` a minor feature broken with a workaround. One person owns it until it closes.
2. Mitigate first: roll back as `release.md` describes, switch the feature off, or restrict access. Write each action and its time as an issue comment.
3. When users are safe, find the cause. A code fix goes through a story like any other change.
4. Close with a short review in the issue: what users experienced, for how long, the timeline, the cause, and what changes. Record the reusable part with `sibyl lesson record` and give it a disposition (a fix, a rule or check, or no action with a reason).

Tell affected users what happened and when it was fixed, following `support.md`.

## With Vite+, alchemy and Cloudflare

Detect problems through the production smoke check and error logs (see `observability.md`); `wrangler tail` streams live logs from the production Worker. Mitigate by redeploying the previous tag to stage `prod` or with `wrangler rollback`. If D1 data was damaged, D1 Time Travel restores a database to an earlier point in time; restore into a new database first and compare before switching.

## Decide

- **Severity and response times.** For example `sev1` acknowledged within 15 minutes around the clock, `sev3` within one business day.
- **On-call.** Who is reachable and how they are alerted.
- **Status communication.** A status page, an in-app banner or direct messages.
- **Review depth.** A written review for every `sev1` and `sev2`, optional for `sev3`.

## Enforced by

- `sibyl eval` reports lessons without a disposition (LRN-001).
- Nothing detects an incident automatically; that is the job of `observability.md`.
