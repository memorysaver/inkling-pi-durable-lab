---
id: R-commits-and-prs
applies_to: {}
enforced_by:
  - kind: prose
---
# Commits and pull requests

## Default

Commit subject in the imperative, at most 72 characters, no trailing period: `Add CSV export`, `Fix timeout on empty upload`. The body states why the change is made and what it does not do; it may be omitted for a self-explanatory one-line change. One commit may contain several files, but one commit does not mix unrelated stories.

A pull request is opened by `sibyl deliver pr --story <id> --base main`, which pushes the attempt branch and writes a description naming the story, its change and the verified head. Keep that description; add context above it if useful. A PR is merged only at its verified head; if the branch moves after verification, run `sibyl verify run` again before merging.

Reviewers read the story and change first, then the diff. A review comment that changes scope becomes a new story, not a commit on the same branch.

## With Vite+, alchemy and Cloudflare

Vite+ installs its Git hook dispatcher with `vp config` (the scaffold's `hooks:setup` script; call it from `prepare` so every install sets it up). The project-owned hook `.vite-hooks/pre-commit` contains `vp staged`, which runs the `staged` checks from `vite.config.ts` on staged files; commit that file, while `.vite-hooks/_` is generated and ignored. Hooks are a local convenience: CI and `sibyl verify run` remain the checks that count.

## Decide

- **Conventional Commits.** Prefixes such as `feat:`/`fix:` are useful when the changelog is generated from commits; otherwise the story ID in the PR carries the classification. State which.
- **Sign-off or signing.** Require `Signed-off-by` or commit signatures where provenance matters; enforce it in branch protection.
- **PR size.** Trunk-based development works when PRs are small. Set a soft limit (for example 400 changed lines) and split stories that exceed it.

## Enforced by

- PR description and branch: `sibyl deliver pr`.
- Merge at the verified head only: `sibyl deliver merge` (`--match-head-commit`).
- Subject format: the host's commit lint, if any. SIBYL does not check commit messages.
