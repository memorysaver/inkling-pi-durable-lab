---
id: R-ci
applies_to: {}
enforced_by:
  - kind: prose
---
# Continuous integration and delivery

## Default

CI runs the same commands as the `[[checks]]` in the active configuration, on every pull request and on every push to `main`. A PR is merged only when that job is green; `sibyl deliver merge` is run after the CI result is observed, not before. CI results are one input to integration; the receipts that SIBYL keeps come from `sibyl verify run`, which executes the configured checks and retains their output. A check that needs another platform can be bound to a workflow and imported: for a story from a run started for its candidate, and for the baseline of the integration branch also from the run the provider started for the push (`sibyl verify remote --branch main --check <id>`, which takes the latest completed run at the branch head when `--run` is omitted).

Deployment is a separate workflow keyed by environment (`environments.md`):

- Pull requests and other branches run CI only, without a deployment, cleanup job, environment or deploy secret. Story `dev` is the local run.
- A push to `main` deploys `staging` and runs its environment checks.
- `prod` is promoted by a workflow run that a person starts for a commit whose staging checks passed; no push or merge deploys it.
- Only the owner starts Promote by `workflow_dispatch` with an explicit commit, or Rollback by `workflow_dispatch` with an explicit commit or previously deployed version; both use `environment: prod`. Shared-login administration stays owner-only by rule, not through a second-person approval claim.

After a production deployment, a person records the promotion: run the production check so its evidence exists, `sibyl gate evaluate <gate>`, then `sibyl release promote <release> --environment prod --by <person>` with the run identity and deployed revision in the release record. A staging deployment is not promoted; the release record keeps its run identity and check results in `data` (`release.md`). CI does not write SIBYL records in this setup.

Skeleton for GitHub Actions (adapt the check commands to the active configuration):

```yaml
# .github/workflows/ci.yml
on:
  pull_request:
  push: { branches: [main] }
jobs:
  checks:
    runs-on: ubuntu-latest
    steps:
      - uses: actions/checkout@v4
      # one step per [[checks]] command, in the same order


```

## With Vite+, alchemy and Cloudflare

Checks run through Vite+ (`vp`), which formats, lints and type-checks in one pass and runs any shell command as a cached task, including Python or Rust tools. The Better-T-Stack scaffold is a monorepo: its root `build` script builds every package with `vp run -r build` (a root `vp build` asks for a directory), and a first test must exist before `vp test` becomes a check, because `vp test` fails when no test exists. CI runs the same commands as the starter checks of `sibyl --skill stack`:

```yaml
# .github/workflows/ci.yml
on:
  pull_request:
  push: { branches: [main] }
jobs:
  checks:
    runs-on: ubuntu-latest
    steps:
      - uses: actions/checkout@v4
      - uses: oven-sh/setup-bun@v2
        with: { bun-version: 1.4.2 }
      - uses: voidzero-dev/setup-vp@v1
        with: { run-install: false }
      - run: bun install --frozen-lockfile
      - run: bun run check
      - run: bun run test
      - run: bun run build
```

The same commands belong in the active SIBYL configuration so `sibyl verify run` executes what CI executes. A story that changes one app can scope a check to its directory with `vp run --filter ./apps/<app> <task>`, matching the story's `paths`:

```toml
[[checks]]
id = "web-build"
command = ["vp", "run", "--filter", "./apps/web", "build"]
environment = "local"
required = false
```

A push to `main` deploys `staging`; pull requests run CI only and deploy nothing.
Staging is required, persistent, and rehearses migrations on accumulated test
data before smoke and end-to-end checks. Version URLs and Worker Previews use
production bindings/storage unless separately isolated, so they are not test
environments (`environments.md`).

Deploy secrets are environment secrets of `staging` and `prod`, each limited to
the single custom deployment branch rule `main`, with no tag rule and no
repository-level deploy secret. Each environment has separate random auth and
owner password credentials, not a shared base. Missing credentials skip only
staging without claiming a deployment and make a promotion fail. The gate below
uses `deployment: false` to avoid a successful deployment record for a skipped
deploy; only the actual deploy job creates one.

No workflow uses `pull_request_target`, starts a PR-driven `workflow_run`, or
gives a PR-started job an environment or deploy secret. Apply the following
complete main-push deployment template after platform setup installs its local
helpers. The `ci.yml` above must exist and pass for that exact commit.

```yaml
# Main alone deploys staging; pull requests and other branches run CI only.
name: Deploy staging
on:
  push:
    branches: [main]
concurrency:
  group: deploy-staging
  cancel-in-progress: false
permissions:
  contents: read
  actions: read
env:
  STAGE: staging
  HEAD_SHA: ${{ github.sha }}
jobs:
  gate:
    runs-on: ubuntu-latest
    timeout-minutes: 45
    environment:
      name: staging
      deployment: false
    outputs:
      enabled: ${{ steps.secrets.outputs.enabled }}
    steps:
      - name: Check that all environment deployment credentials are set
        id: secrets
        env:
          CLOUDFLARE_API_TOKEN: ${{ secrets.CLOUDFLARE_API_TOKEN }}
          CLOUDFLARE_ACCOUNT_ID: ${{ secrets.CLOUDFLARE_ACCOUNT_ID }}
          BETTER_AUTH_SECRET: ${{ secrets.BETTER_AUTH_SECRET }}
          OWNER_PASSWORD: ${{ secrets.OWNER_PASSWORD }}
        run: |
          if [ -n "$CLOUDFLARE_API_TOKEN" ] && [ -n "$CLOUDFLARE_ACCOUNT_ID" ] && [ -n "$BETTER_AUTH_SECRET" ] && [ -n "$OWNER_PASSWORD" ]; then
            echo "enabled=true" >> "$GITHUB_OUTPUT"
          else
            echo "enabled=false" >> "$GITHUB_OUTPUT"
            echo "::notice::Staging credentials missing; deployment skipped, no deployment success recorded."
          fi
      - name: Wait for CI to pass on this commit
        if: steps.secrets.outputs.enabled == 'true'
        env:
          GH_TOKEN: ${{ github.token }}
          EVENT: ${{ github.event_name }}
        run: |
          for _ in $(seq 1 120); do
            run=$(gh run list --repo "$GITHUB_REPOSITORY" --workflow ci.yml --commit "$HEAD_SHA" \
              --event "$EVENT" --limit 1 --json status,conclusion,url \
              --jq '.[0] | select(.) | "\(.status) \(.conclusion) \(.url)"')
            read -r status conclusion url <<< "$run"
            if [ "$status" = completed ]; then
              echo "CI $conclusion: $url"
              [ "$conclusion" = success ] && exit 0
              echo "::error::CI did not pass on $HEAD_SHA ($conclusion); not deploying."
              exit 1
            fi
            echo "waiting for CI on $HEAD_SHA (${status:-not started})"
            sleep 20
          done
          echo "::error::CI did not finish on $HEAD_SHA within 40 minutes."
          exit 1

  deploy:
    needs: gate
    if: needs.gate.outputs.enabled == 'true'
    env:
      BETTER_AUTH_SECRET: ${{ secrets.BETTER_AUTH_SECRET }}
      OWNER_PASSWORD: ${{ secrets.OWNER_PASSWORD }}
    runs-on: ubuntu-latest
    timeout-minutes: 30
    environment:
      # GitHub records a deployment to environment staging per pushed commit; Promote requires a
      # successful one for the commit it promotes.
      name: staging
      url: ${{ steps.smoke.outputs.web }}
    steps:
      - uses: actions/checkout@v4
        with:
          ref: ${{ env.HEAD_SHA }}
      - uses: oven-sh/setup-bun@v2
        with:
          bun-version: 1.4.2
      - uses: voidzero-dev/setup-vp@v1
        with:
          run-install: false
      - name: install
        run: bun install --frozen-lockfile
      - name: Require independent environment application credentials
        run: |
          test "${#BETTER_AUTH_SECRET}" -ge 32
          test "${#OWNER_PASSWORD}" -ge 12
      # alchemy keeps stage state in a Cloudflare state store: one Worker per account, bootstrapped
      # once by the owner with `alchemy provider cloudflare bootstrap` (docs/setup/deploy.md), never
      # by CI. CI passes --yes (scripts/alchemy-guard.ts) only to approve this stack's own plan, but
      # in alchemy 2.0.0-beta.79 --yes would also create a missing state store or upgrade an
      # outdated one, so this step fails the job when the store is absent instead of letting CI
      # create it. alchemy 2.0.0-beta.79 always uses the Worker named alchemy-state-store.
      - name: Require the bootstrapped state store
        env:
          CLOUDFLARE_API_TOKEN: ${{ secrets.CLOUDFLARE_API_TOKEN }}
          CLOUDFLARE_ACCOUNT_ID: ${{ secrets.CLOUDFLARE_ACCOUNT_ID }}
          STATE_STORE_WORKER: alchemy-state-store
        run: |
          bun scripts/release.ts state-store

      - name: deploy
        env:
          CLOUDFLARE_API_TOKEN: ${{ secrets.CLOUDFLARE_API_TOKEN }}
          CLOUDFLARE_ACCOUNT_ID: ${{ secrets.CLOUDFLARE_ACCOUNT_ID }}
          OWNER_PASSWORD: ${{ secrets.OWNER_PASSWORD }}
        run: bun run deploy -- --stage "$STAGE"
      - name: smoke
        id: smoke
        env:
          CLOUDFLARE_API_TOKEN: ${{ secrets.CLOUDFLARE_API_TOKEN }}
          CLOUDFLARE_ACCOUNT_ID: ${{ secrets.CLOUDFLARE_ACCOUNT_ID }}
          OWNER_PASSWORD: ${{ secrets.OWNER_PASSWORD }}
        run: |
          set -o pipefail
          # Worker names follow packages/infra/stage-names.ts.
          subdomain=$(bun scripts/release.ts subdomain | jq -er .subdomain)
          web="https://__PROJECT__-web-$STAGE.$subdomain.workers.dev"
          api="https://__PROJECT__-server-$STAGE.$subdomain.workers.dev"
          echo "web=$web" >> "$GITHUB_OUTPUT"
          OWNER_EMAIL=$(sed -n 's/^OWNER_EMAIL=//p' apps/server/.env.schema)
          export OWNER_EMAIL
          bun scripts/smoke.ts "$web" "$api" | tee smoke.txt
          {
            echo "### Stage $STAGE"
            echo "Web: $web  API: $api"
            echo '```'
            cat smoke.txt
            echo '```'
          } >> "$GITHUB_STEP_SUMMARY"
```

Only the owner starts production Promote or Rollback by workflow_dispatch, with
environment prod and the explicit commit/version inputs described above. First
production is an explicit Initialize production path of Promote; a release adding
a Durable Object class migration needs the full-traffic path. Complete production
workflows and guards are in `sibyl --skill platform --ref files`.

Workflow files, secrets, environments, rulesets, runners and Git release tags
are changed only by the owner. Agents use the owner's login and leave these
operations to the owner by following project rules; a ruleset cannot stop this
login from starting workflows or changing settings. Live clients and computers
doing real work connect to prod, so main-to-staging does not redirect live work.

The workflow writes the version IDs, Version URLs, deployment IDs and smoke results to its run summary so the person who promotes can copy them into the release record (`release.md`).

Setup steps are not repeated here. SIBYL's bundled default-stack procedure (`sibyl --skill stack`: scaffold, starter checks, `ci.yml`, hooks, task cache and the account-free local run) sets up what this rule describes. Its platform setup procedure (`sibyl --skill platform`: Cloudflare token, environment secrets, deploy and promotion workflows, first deploy and prod check/gate) supplies the complete setup. This rule keeps the project's choices.

Toolchain rule: pin the exact `vite-plus` version. Upgrade it through `vp migrate` in its own story, because Vite+ is pre-1.0 and its configuration keys may change. Tasks run in a clean environment; list variables a task reads in `env` (affects the cache) or `untrackedEnv` (does not), and set `cache: false` on deploy tasks; the stack's `deploy` and `destroy` scripts call the guard with `bun run`, never through `vp run`.

## Decide

- **Platforms.** Add operating systems or runtimes to the matrix when the product ships there; report which environment actually ran in evidence.
- **Preview deployments.** PR deployments require a separate accepted contract; this default runs PR CI without environments or deploy secrets.
- **Required status checks.** Name the CI job in branch protection so merges wait for it. Where the host offers no branch protection, `branching.md` names the fallback.
- **Task runner.** Turborepo (`turbo run <task> --filter=[<base>...HEAD]`) selects changed packages from a git range, which Vite+ does not yet offer, and has a remote cache; choose it when those matter more than one toolchain. Nx is the other option Better-T-Stack offers; the three are mutually exclusive.
- **Deployment without alchemy.** A single Worker may use Workers Builds through an accepted contract that preserves CI-only PRs, main-to-staging and owner-only production promotion. Other providers must preserve the same boundaries.

## Enforced by

- Configured checks: `sibyl verify run` (local receipts) and the CI job (host status).
- Promotion: `sibyl release promote` refuses without current environment gates.
- Nothing checks that only the promotion workflow deploys `prod`; review the workflow files when they change.
- Nothing checks that CI and the configuration run the same commands; review the workflow file when the configuration changes.
