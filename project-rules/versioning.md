---
id: R-versioning
applies_to: {}
enforced_by:
  - kind: prose
---
# Versioning

## Default

Semantic versioning, `MAJOR.MINOR.PATCH`. The version changes only when a release record is created with `sibyl release new`; integrating a story does not bump it. Until the first release the version is `0.1.0`, and any change may be breaking while the major version is `0`.

- `PATCH`: fixes with no interface change.
- `MINOR`: new behavior that keeps existing interfaces working.
- `MAJOR`: a change that requires consumers to adapt.

The version is written in one place per stack and read from there everywhere else: `Cargo.toml` for Rust, `package.json` for Node, `pyproject.toml` for Python, or a `VERSION` file otherwise. Tag the integration head that a release promotes to production as `v<version>`.

## With Vite+, alchemy and Cloudflare

In a Better-T-Stack monorepo the apps (`apps/web`, `apps/server`) deploy together as one alchemy stage, so one version for the repository in the root `package.json` is the simple default. The release record lists every app the stage deploys, and the tag `v<version>` marks the commit that `prod` runs.

## Decide

- **Pre-release identifiers.** Use `-rc.N` on tags that reach staging before production, or deploy the same version to staging and then production and tag once. State which; either way the release record is promoted once, to production.
- **Calendar versioning.** Products released on a fixed cadence may prefer `YYYY.MM.N`; keep the "bump at release record" rule.
- **Multiple packages.** A monorepo either versions packages independently (each has its own release records) or in lockstep (one release record lists every package). State which.

## Enforced by

- The release record: `sibyl release new` names the promoted stories; its `data` retains the deployed revision and tag.
- Nothing checks that the version file and the tag agree. Add a check when the release procedure exists, for example:

```toml
[[checks]]
id = "version-tag"
command = ["sh", "-c", "test \"v$(cat VERSION)\" = \"$(git describe --tags --abbrev=0)\""]
environment = "local"
required = false
```
