---
id: R-security
applies_to: {}
enforced_by:
  - kind: prose
---
# Security

## Default

- **Secrets never enter the repository.** Keep them in the platform's secret store and the CI host's secret settings. Scan every change and the history for secrets in CI, and locally before committing when possible.
- **Least privilege.** CI and deployment tokens have only the permissions they use and are rotated when someone leaves or a token may have leaked. A leaked secret is revoked first, then removed from history.
- **Dependencies.** Commit the lockfile. Review dependency updates weekly; an update is a normal story when it changes behavior. Run the ecosystem's audit command in CI and treat critical findings as issues.
- **Reporting.** A `SECURITY.md` at the root tells people how to report a vulnerability privately.
- **Access.** Review who can push, merge, deploy and read production data when the team changes.

## With Vite+, alchemy and Cloudflare

Agents use the owner's login and follow the project rules themselves. Rulesets
without bypass bind that login too. The agent merges its own PR with
`sibyl deliver merge` only after configured checks pass in `sibyl verify run`,
independent review is recorded with `policy.independent_review = true`, required
PR checks pass and `main` has not advanced past the verified base. If main
advances, update and verify again. No person is required to perform the merge.

Only the owner starts production Promote by `workflow_dispatch` with an explicit
commit, or Rollback by `workflow_dispatch` with an explicit commit or previously
deployed version. Both use `environment: prod`. The owner alone changes workflow
files, secrets, environments, rulesets, runners and Git release tags. Agents leave
these operations to the owner by following the rules: the shared owner's login
can start workflows or change settings despite the rulesets. Live clients and
computers doing real work connect to `prod`; a merge deploying `staging` cannot
redirect live work before promotion.

Deploy secrets are environment secrets of `staging` and `prod`, each with a
custom deployment branch policy whose only rule is branch `main`, with no tag
rule. There is no repository-level deploy secret. Each environment has its own
deployment identity, independently random auth secret and owner password, with
no shared base or derivation. Missing deployment credentials skip only staging
without claiming deployment success and make a production promotion fail.

Pull requests run CI only and receive no deploy secret or environment.


Store Worker secrets through alchemy (for example `Config.Redacted` in `alchemy.run.ts`), never in `wrangler` configuration or `.env` files that are committed. Change secrets and variables only through alchemy, not with `wrangler secret put` or the dashboard: those deploy a new Worker version at once, outside the promotion (`environments.md`), and alchemy does not see the change. The staging and prod environments' Actions secrets hold what alchemy 2 and the application read:

- `CLOUDFLARE_API_TOKEN`, created with only the account permissions the deploy needs and scoped to one account, and `CLOUDFLARE_ACCOUNT_ID`. Promotion and rollback by version ID need no permission beyond the deploy's.
- The application's secrets per stage: `BETTER_AUTH_SECRET` (a random value of at least 32 characters, different for every stage) and `OWNER_PASSWORD` (independent per environment). `CORS_ORIGIN` is computed from the same-stage web Worker, not a shared secret.

Version URLs of `prod` candidates are public while enabled; protect them with Cloudflare Access or accept that (`environments.md`).

Local development uses placeholder Cloudflare values and local `.env` files that Git ignores (see `environments.md`); a local run never needs a real token. SIBYL's platform setup procedure (`sibyl --skill platform`) covers creating the token and setting the secrets without printing them. Pin the `vite-plus` version and update it through `vp migrate` as its own story.

A CI job that scans the full history:

```yaml
secrets:
  runs-on: ubuntu-latest
  steps:
    - uses: actions/checkout@v4
      with: { fetch-depth: 0 }
    - run: |
        curl -sSfL https://github.com/gitleaks/gitleaks/releases/download/v8.30.1/gitleaks_8.30.1_linux_x64.tar.gz | tar -xz gitleaks
        ./gitleaks git --no-banner --redact --verbose .
```

## Decide

- **Scanner and hooks.** Which secret scanner and whether a local hook runs it before each commit.
- **Update automation.** Dependabot or Renovate, and how updates are grouped.
- **Review for sensitive changes.** Whether authentication, payment or data-access changes require a second reviewer (`policy.independent_review` in the active configuration).

## Enforced by

- The secret scanning job in CI, when adopted; `sibyl eval` reports projects without secret scanning (OPS-003) and without a lockfile (OPS-004).
- `sibyl deliver` lists this rule before integration.
