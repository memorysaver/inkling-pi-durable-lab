---
id: R-docs
applies_to: {}
enforced_by:
  - kind: prose
---
# Documents

## Default

The repository root holds only entrypoints and tool configuration: `README.md`, `AGENTS.md`, `CHANGELOG.md`, `LICENSE`, and files that tools require at the root. Everything else has a home:

| Kind | Location | Written by |
| --- | --- | --- |
| Product direction, journeys, decisions | the roadmap store (`project-roadmap/`), decisions under `decisions/` | `sibyl roadmap`, `sibyl decision` |
| Design notes and contracts | the designs store (`docs/design/`), `YYYY-MM-DD-<topic>.md` | the design procedure |
| Changes, stories, attempts, receipts | the ledger store (`project-ledger/`) | SIBYL commands only |
| Verification and integration reports | `project-ledger/evidence/` | the validate and deliver procedures |
| Binary evidence (screenshots, recordings, exported traces) | `project-ledger/evidence/<story>/` | the agent or person who observed it |
| Reusable lessons | the lessons store (`lesson-learned/`) | `sibyl lesson record` |
| Project rules and procedures | the rules store (`project-rules/`), indexed in its `README.md` | this project |
| Setup, operations, environment notes | `docs/setup/` | this project |

Store paths come from the active configuration; the defaults above are what `sibyl init` writes. Do not edit ledger records by hand; use the command that owns them. Binary evidence sits next to the text report that cites it, in the story's directory; keep each file small and name it after what it shows. Keep evidence out of the designs store.

## With Vite+, alchemy and Cloudflare

Better-T-Stack keeps `bts.jsonc` at the root so later `create-better-t-stack add` commands understand the project; keep it. alchemy keeps local state under `.alchemy/` (see `environments.md`); add `.alchemy/` to `.gitignore`, together with `.wrangler/`, `.dev.vars` and local `.env` files. Infrastructure code lives in `packages/infra/alchemy.run.ts`; document the stage names (local `dev`, deployed `staging` and `prod`), the Worker and D1 names, and secret names (never values) in `docs/setup/`. Promotion and rollback results go in release records, not in `docs/setup/`.

## Decide

- **Additional document kinds.** Research, audits or prototypes get their own `docs/<kind>/` directory, added to this table with a naming rule.
- **Generated documentation.** API docs or site output belong in build output or a documentation site, not in the stores.

## Enforced by

- Record structure and links: `sibyl check`.
- Directory placement: review. Nothing moves files automatically.
