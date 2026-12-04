---
id: R-changelog-policy
applies_to: {}
enforced_by:
  - kind: prose
---
# Changelog policy

This file is the rule for keeping a changelog. The changelog itself is `CHANGELOG.md` at the repository root.

## Default

`CHANGELOG.md` at the repository root, in the Keep a Changelog format. It has an `## [Unreleased]` section at the top and one `## [<version>] - <date>` section per release, newest first. Entries are grouped under `### Added`, `### Changed`, `### Fixed`, `### Removed`.

- When a story is integrated, its attempt adds one line under `Unreleased` in the group that fits, naming the story ID, for example `- Add export to CSV (S-42).` The line is part of the story's scope, so list `CHANGELOG.md` in the story's `paths`.
- When `sibyl release new` creates a release, rename `Unreleased` to the version and date and open a new empty `Unreleased`.
- Internal changes with no user-visible effect are not listed; the story and its receipts remain the record.

## With Vite+, alchemy and Cloudflare

Keep one `CHANGELOG.md` at the repository root while apps deploy together as one alchemy stage; prefix entries with the app when it helps, for example `- web: Add export to CSV (S-42).`

## Entries carried by stories

A project can keep the line in the story instead of in the file. Set `changelog = "story"` under `[policy]` in the configuration. Then:

- Each story carries `data.changelog`: `{group, text}` with the group that fits and one line of text, or `{none: reason}` when it changes nothing a user sees. Write it when the story is written; `CHANGELOG.md` is not in the story's `paths`, so two user-visible stories no longer share a file.
- `sibyl deliver plan` lists a missing entry and `sibyl deliver pr` refuses without one.
- `sibyl changelog` prints the lines of the integrated stories that are not yet in a version tag. `sibyl changelog --write` adds them to `Unreleased`, keeps the lines already there and changes nothing else. Run it when cutting a release, before renaming `Unreleased`.

`sibyl changelog` reads `data.changelog` in either mode, so a project can move story by story.

## Decide

- **Audience.** A changelog for end users describes behavior; one for developers may also list dependency and tooling changes. State which and keep it consistent.
- **Generation.** Teams that generate the changelog from commit messages must follow `commits-and-prs.md` strictly; the hand-written `Unreleased` section then becomes review material instead of the source.
- **Per-app changelogs.** When apps are versioned independently, keep `apps/<app>/CHANGELOG.md` and one release record per app.

## Enforced by

- Story scope: a story that changes user-visible behavior lists `CHANGELOG.md` in `paths`, so a missing entry is visible in the verification plan.
- With `policy.changelog = "story"`: `sibyl check` reports a malformed `data.changelog`, and `sibyl deliver pr` refuses a story without one.
- Optional check that the file keeps its structure:

```toml
[[checks]]
id = "changelog-format"
command = ["sh", "-c", "grep -q '^## \\[Unreleased\\]' CHANGELOG.md"]
environment = "local"
required = false
```
