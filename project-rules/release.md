---
id: R-release
applies_to: {}
enforced_by:
  - kind: prose
---
# Release

## Default

A release puts a set of integrated stories in front of users under one version. Release when those stories are useful together; there is no fixed calendar until the team sets one under Decide.

1. Choose the integrated stories that ship and create the release record with `sibyl release new`, listing them in `refs` and the production gates in `required_gates`. A release record takes one promotion (`sibyl --skill`, Delivery and release), so it has no gate for an earlier environment.
2. Bump the version as `versioning.md` says and move the `Unreleased` entries in `CHANGELOG.md` under that version as `changelog-policy.md` says.
3. Deploy to each environment in the order `environments.md` gives and run that environment's checks; keep the run identity and check results of each earlier environment in the release record's `data`. After the production deployment, confirm the production gates with `sibyl gate evaluate` and record the release once with `sibyl release promote <release> --environment prod --by <person>`.
4. Tag the commit production runs as `v<version>` and record the deployed revision, the CI run and the smoke result in the release record.

If a release hurts users, restore the previous version first and fix forward after; follow `incidents.md` when users were affected.

## With Vite+, alchemy and Cloudflare

Every push to `main` reaches stage `staging`; stage `prod` changes only when a person starts the promotion workflow (`environments.md`, `ci.md`). A release:

1. Create the release record for the stories integrated since the last release, with a production gate that covers every one of them. `staging` gets no gate and no promotion on the release record.
2. Choose the commit on `main` whose staging deploy and checks passed, and record in the release record's `data` that staging deploy run and its check results.
3. Start the promotion workflow with that commit. It records the D1 Time Travel restore point before its upload migrates production D1.
4. Record in the release record's `data`: the commit, the promotion run URL, the D1 restore point and, per Worker, the candidate version ID, the previous version ID (the rollback target), the Version URL, the deployment ID and the smoke result on the Version URL and the stable URL.
5. Evaluate the production gate, record the release once with `sibyl release promote <release> --environment prod --by <person>` and tag the commit `v<version>`.

To restore the previous version, roll back each Worker by version ID to the previous version ID in the release record (`wrangler rollback <previous-version-id> --name <worker> --message "<reason>"`, with the workflow's pinned `wrangler`), web first, then API, and record the rollback, its deployment IDs and the reason. A rollback leaves D1 as it is: expand-only migrations keep the previous version working. Otherwise fix forward with a new migration, or restore D1 to the recorded restore point, which discards every later write and is the owner's decision. Do not roll back by deploying an old tag through alchemy: that uploads new versions instead of serving the ones that ran before.

## Decide

- **Manual or automatic promotion.** Keep production a workflow a person starts so a release is promoted on purpose, or promote automatically once staging passes. Manual promotion suits apps with paying customers or data migrations; the default stack starts manual.
- **Cadence.** On demand, weekly or per milestone. A regular cadence makes changelog entries and user announcements predictable.
- **Who promotes.** Name the people allowed to promote to production; the host's environment protection enforces it where the plan offers it, and otherwise anyone who can start the promotion workflow can promote.
- **Hotfixes.** A hotfix is a normal story delivered first; only the release step is expedited.

## Enforced by

- `sibyl release promote` refuses without current gates for the target environment and records the rules it followed.
- The version and tag check in `versioning.md`, if adopted.
- Nothing checks that every deployment has a release record; review the deploy history against release records.
