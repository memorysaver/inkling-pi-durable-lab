---
id: R-support
applies_to: {}
enforced_by:
  - kind: prose
---
# Support

## Default

Support is how users get answers and how their problems reach the team.

- Offer one channel users can find easily (an email address, a form or a chat) and state when they can expect an answer, for example within one business day.
- Answer from the documentation when it covers the question; if it does not, answer and then improve the documentation.
- A reproducible problem becomes an issue as `issues.md` describes, with the user's words and details attached. An outage becomes an incident as `incidents.md` describes.
- Close the loop: tell the user when their problem is fixed.
- Never ask for passwords or share another user's data. Keep reply templates in `docs/support/`.

## With Vite+, alchemy and Cloudflare

Ask for the time, what the user was doing and, when the app shows it, the request ID; structured request logs (see `observability.md`) then locate the failing request in Workers Logs. Reply templates can link the status of the related issue.

## Decide

- **Channels and hours.** Where users reach you and when you answer.
- **Response targets.** First reply and resolution targets per kind of request.
- **Drafted replies.** Whether an agent may draft replies, and that a person reviews them before sending.

## Enforced by

- Nothing checks support automatically; review unanswered requests weekly.
