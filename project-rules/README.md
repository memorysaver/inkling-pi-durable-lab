# Project rules

Project-specific maintenance rules belong here. Index each rule by task or path, purpose, and file. Add code, testing, package, DevOps, and release rules when the project needs them. Link executable settings instead of duplicating command flags.

<!-- sibyl-standard-rules: start -->
## Standard rules

Written by `sibyl init`; edit in place. Each file states its default, what to decide and what enforces it.

- [branching](branching.md): One integration branch, short-lived attempt branches, how work is merged.
- [versioning](versioning.md): Semantic versions, when the version bumps, where it lives.
- [changelog-policy](changelog-policy.md): Keep a Changelog format for the root CHANGELOG.md and when entries are written.
- [environments](environments.md): dev, staging and prod as promotions with gates and recorded deployments.
- [commits-and-prs](commits-and-prs.md): Commit message form and pull request expectations.
- [ci](ci.md): CI runs the configured checks; deployment workflow and how promotions are recorded.
- [docs](docs.md): Where documents and records live.
- [release](release.md): How integrated stories reach users under a version, and how to roll back.
- [incidents](incidents.md): What to do when users are affected: mitigate, understand, fix, learn.
- [issues](issues.md): Where bug reports and requests arrive and how they become stories.
- [support](support.md): How users get answers and how their problems reach the team.
- [observability](observability.md): Structured logs, health checks, one place to look and alerts.
- [security](security.md): Secrets, least privilege, dependencies and vulnerability reports.
<!-- sibyl-standard-rules: end -->
