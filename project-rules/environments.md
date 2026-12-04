---
id: R-environments
applies_to: {}
enforced_by:
  - kind: prose
---
# Environments and promotion

## Default

Three environments. Code moves between them by promotion, not by branches.

| Environment | What runs there | How it gets there |
| --- | --- | --- |
| `dev` | Account-free local run with local state | The developer runs the candidate locally; pull requests run CI only and deploy nothing |
| `staging` | The head of `main`, with its own data | CI deploys every push to `main` and runs the environment's checks; the release record keeps that run and its check results in `data`, with no promotion recorded for `staging` |
| `prod` | A commit whose staging checks passed | The owner starts the promotion; the release is recorded once with `sibyl release promote <id> --environment prod --by <person>` when its production gates are current |

A release record (`sibyl release new`) lists the integrated stories it ships in `refs` and names its production gates in `required_gates`. A gate is a record with `data.environment` set and `required_checks` naming checks whose evidence must exist for that environment; `sibyl gate evaluate <id>` reports whether it is current. A release record takes one promotion (`sibyl --skill`, Delivery and release), so it carries only gates for `prod`, and `staging` is evidenced by its deploy run and checks in the release record's `data`. Promotion is refused until every gate on the release is current for the target environment and the gates cover every story in the release.

After the deployment runs, record what happened in the release record's `data`: deployed revision, CI run identity, smoke test result, who approved. The deployed state must be reachable from the stories it contains.

## With Vite+, alchemy and Cloudflare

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

Pull requests run CI only: no deployment, cleanup, environment or deploy secret.


| Environment | alchemy stage | Created by |
| --- | --- | --- |
| `dev` | none; `alchemy dev` with local state | a developer, with no Cloudflare account |
| `staging` | `staging` | CI on every push to `main`: migrations run on the test data that earlier deploys accumulated, then smoke and end-to-end checks |
| `prod` | `prod` | the promotion workflow, which the owner starts for a commit whose staging checks passed |

A push to `main` deploys stage `staging`; nothing but the promotion workflow deploys `prod`.

Each deployed stage is isolated: its own Workers, D1, KV, Durable Objects and secrets, with state in the Cloudflare state store so CI and developers share it. Cloudflare's [Version URLs](https://developers.cloudflare.com/workers/versions-and-deployments/version-urls/) and [Worker Previews](https://developers.cloudflare.com/workers/previews/) are not test environments: a Version URL runs with the production Worker's bindings, and a Preview uses production D1 unless it binds another database, and its service bindings call production Workers. Test stories locally as `dev` and integrated releases on persistent `staging`; use a Version URL only to check a `prod` candidate before it takes traffic.

One build serves every stage. The web Worker serves the API routes (`/rpc/*`, `/api/auth/*`) by forwarding the request to the API Worker over a service binding, so the browser talks to one origin and the bundle carries no stage-specific URL. The commit checked on `staging` is the commit promoted; alchemy builds it again for `prod`, and the Version URL check verifies that build. On its Version URL the web candidate still calls the live API Worker over the service binding, so the new web and API first run together on the stable URLs after the API is deployed; to check the pair before it takes traffic, use [version overrides](https://developers.cloudflare.com/workers/versions-and-deployments/version-overrides/). Better-T-Stack's scaffold is cross-origin instead: it builds the API URL into the web bundle (`VITE_SERVER_URL`) and allows one origin (`CORS_ORIGIN`). Make it same-origin in a story before the first `staging` deploy.

`prod` changes only by promotion and rollback of Worker [versions](https://developers.cloudflare.com/workers/versions-and-deployments/), in the promotion workflow (`ci.md`):

1. Record a D1 [Time Travel](https://developers.cloudflare.com/d1/reference/time-travel/) restore point (`wrangler d1 time-travel info <database>`) and each Worker's live version, the rollback target. The restore point comes first because the next step migrates production D1 before any check.
2. Run `bun run deploy -- --stage prod`, with each Worker's `version` set to `{ traffic: 0, alias: "candidate", tag: <commit> }` in `alchemy.run.ts` for stage `prod` (`candidate-<worker>` must stay within 63 characters). alchemy applies pending migrations to production D1 and uploads each Worker's new version without serving it. A Worker's first deploy always serves at 100% and has no rollback target.
3. Check each candidate on its Version URL (`https://candidate-<worker>.<subdomain>.workers.dev`), against production data.
4. Deploy the API Worker, then the web Worker, by version ID (`wrangler versions deploy <version-id>@100% --name <worker> -y`), and smoke-check the stable URLs.
5. On failure, [roll back](https://developers.cloudflare.com/workers/versions-and-deployments/rollbacks/) by version ID (`wrangler rollback <previous-version-id> --name <worker> --message "<reason>"`), web first, then API.

Promotion and rollback never change the `version.traffic` value: alchemy then uploads the code again, and the version that serves is not the one checked. A release adding a Durable Object class migration needs the full-traffic path. A 0% upload carries only what a version holds; script-level settings such as observability and limits apply on the next full deploy. The scaffold has no `wrangler` dependency; the workflow pins one (`bunx wrangler@<version>`) or calls the Workers REST API. Worker secrets and variables change only through alchemy (`security.md`).

Migrations are expand-only per release: add tables, and columns that are nullable or have a default; drop or rename in a later release, once no version that needs the old shape can be a rollback target. alchemy applies migrations when it uploads, so the version still serving reads the new schema, and a Worker rollback leaves D1 as it is. Migrations run only through alchemy, which keeps its own migration table; never run `wrangler d1 migrations apply` on a stage's database. A Time Travel restore rewinds every write after the restore point.

The local run needs no Cloudflare account. `alchemy.run.ts` uses `Alchemy.localState()` (files under `.alchemy/`, ignored by Git) unless a deploy selects the Cloudflare state store, because the scaffold's Cloudflare state store creates a Worker in the account even for `alchemy dev`. The infrastructure package's `dev` script sets `CI=true` and placeholder `CLOUDFLARE_ACCOUNT_ID` and `CLOUDFLARE_API_TOKEN`: alchemy 2 requires both even when every resource is local, and without `CI` it reads the `~/.alchemy` profile instead. It also sets `ALCHEMY_HOME=.alchemy/home` and `ALCHEMY_TELEMETRY_DISABLED=1`, so a local run writes nothing under the user's `~/.alchemy`; `deploy` and `destroy` do not set them and read the owner's real profile.

Guard against ambient cloud profiles. A computer may hold another project's alchemy profile, including a production one, and alchemy falls back to the profile named `default`. The `deploy` and `destroy` scripts refuse unless the caller passes an explicit `--stage` and names the profile called exactly after this project (`ALCHEMY_PROFILE` or `--profile <project>`), or runs in CI with the selected stage's GitHub environment secrets and no profile. A profile whose name only starts with the project's name belongs to another project. Never rely on the `default` profile.

Record a `prod` promotion in the release record's `data` as `release.md` lists: the commit, the run URL, the D1 restore point and, per Worker, the candidate and previous version IDs, the Version URL, the deployment ID and the smoke result. A gate check for an environment calls a path the scaffold serves; the Better-T-Stack server answers `OK` at `/`:

```toml
[[checks]]
id = "smoke-prod"
command = ["curl", "--fail", "--silent", "https://api.example.com/"]
environment = "prod"
required = false
```

A dedicated health route (for example `/healthz`) is a project addition; add it to the server before a check calls it.

## Decide

- **Environment names and count.** Additional environments require an accepted contract and isolated checks. Staging is required by this default; it is not optional.
- **Who may promote.** Only the owner starts Promote or Rollback; the shared login makes this owner-only by rule, not a second-person approval enforced by an environment label.
- **Environment checks.** A staging or production check verifies the deployed system, not the source: a health endpoint, a smoke test, or a query of the deployment run. Its `environment` field must match the gate.
- **Promotion changes.** Changing who may promote requires a new accepted authority decision; this default enables no automatic production promotion.
- **Gradual rollout.** Deploy a candidate to a percentage first ([gradual deployments](https://developers.cloudflare.com/workers/versions-and-deployments/gradual-deployments/)); it matters once a custom domain allows version affinity.
- **Access to Version URLs.** Version URLs need the Worker's `workers.dev` previews enabled and are unavailable for a Worker that implements a Durable Object. They are public while enabled. Protect them with Cloudflare Access (CI checks then need an Access service token), or accept that they are public.
- **Staging data.** How `staging`'s test data is seeded and refreshed so migrations meet realistic history.

## Enforced by

- `sibyl release promote`: requires an unreleased release record, a non-local environment, attribution, and current gates for that environment covering every member; it refuses a release that also lists a gate for another environment.
- `sibyl gate evaluate`: reports missing evidence per environment.
- Nothing checks that migrations are expand-only or that only the promotion workflow changes `prod` traffic; review each migration and the deploy history.
- Example environment check in the active configuration:

```toml
[[checks]]
id = "smoke-staging"
command = ["curl", "--fail", "--silent", "https://staging.example.com/healthz"]
environment = "staging"
required = false
```
