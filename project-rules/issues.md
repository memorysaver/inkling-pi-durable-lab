---
id: R-issues
applies_to: {}
enforced_by:
  - kind: prose
---
# Issues

## Default

GitHub Issues is where bug reports, feature requests and questions arrive. Label each as `bug`, `feature`, `question` or `incident`.

- Triage once a week, or daily while there are open `bug` issues: reproduce bugs, ask for missing details, and decide for each issue: do it, do it later, or not do it with a reason.
- Work that will be done goes through the design procedure (`sibyl --skill design`): it becomes a change and a story. Put the issue URL in the story's `data.issue` and the story ID in an issue comment.
- The pull request from `sibyl deliver pr` names the story; add `Closes #<number>` so the issue closes when the story is integrated.
- Answer `question` issues and close them, turning repeated questions into documentation (see `support.md`).

## With Vite+, alchemy and Cloudflare

Ask bug reporters for the time, the page or endpoint, and the request ID when the app shows one; those find the matching entries in Workers Logs. Keep issue forms under `.github/ISSUE_TEMPLATE/` so reports arrive with these fields.

## Decide

- **Tracker.** GitHub Issues, or another tracker such as Linear; keep the story-to-issue link either way.
- **Triage cadence and owner.** Who triages and how often.
- **Public or private.** Whether users file issues directly or through support.

## Enforced by

- Nothing checks issue links automatically; review them during triage.
