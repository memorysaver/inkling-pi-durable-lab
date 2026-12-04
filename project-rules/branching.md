---
id: R-branching
applies_to: {}
enforced_by:
  - kind: prose
---
# Branching

## Default

Trunk-based development. There is one integration branch, `main`, and it is always releasable. Work never lands on `main` directly: `sibyl dispatch start` creates a short-lived attempt branch in its own worktree, the change is verified there, and `sibyl deliver pr --base main` or `sibyl deliver merge --local` integrates it. An attempt branch lives for one story and is deleted after integration.

Why one branch: SIBYL records one integration per story and binds verification evidence to one commit. A second long-lived branch would need a second merge that no record, receipt or check covers.

Rules of the trunk:

Agents use the owner's login and follow the project rules themselves. Rulesets
without bypass bind that login too. The agent merges its own PR with
`sibyl deliver merge` only after configured checks pass in `sibyl verify run`,
independent review is recorded with `policy.independent_review = true`, required
PR checks pass and `main` has not advanced past the verified base. If main
advances, update and verify again. No person is required to perform the merge.


- `main` is protected: no direct pushes, no force pushes, changes arrive through a verified story.
- A story is small enough to integrate within days. If it is not, split it into stories under one layer.
- Unfinished work merges behind a feature flag that is off where users would see it, so `main` stays releasable without a second branch.
- Integration merges use the GitHub merge method configured for the repository; `sibyl deliver merge` uses squash and records the squash commit as the integration head. Do not rebase or amend a verified attempt branch after `verify run`; that changes the verified head.
- Optimistic merge is a choice (see Decide). Without it, a `main` that moved outside the ledger means: rebase, verify and review the new candidate.
- Fix forward. A bad integration is corrected by a new story, or reverted with a new story that records the revert.

## With Vite+, alchemy and Cloudflare

The default stack scaffolded by Better-T-Stack (`--runtime workers --web-deploy cloudflare --server-deploy cloudflare --addons vite-plus`) fits this model without extra branches. Branches and environments are separate: an environment receives a commit of `main` by promotion (`environments.md`), so there is no `dev`, `staging` or `release/*` branch.

- Pull requests run CI only, with no deployed stage, environment or deploy secret. Story `dev` is the account-free local run.
- A push to `main` deploys stage `staging`.
- Stage `prod` receives only a commit that a person promotes after its staging checks passed.

Unfinished work merges behind a feature flag that is off in `prod`.

## Decide

- **Merge method.** Squash keeps one commit per story on `main` and is what `sibyl deliver merge` does. A merge commit preserves the attempt branch history and the verified head as an ancestor; choose it when receipts must point at commits that survive on `main` (see the local route in `sibyl --skill deliver`). Rebase-merge rewrites the verified head and is not recommended.
- **Optimistic merge.** `policy.merge = "optimistic"` lets `sibyl deliver merge` integrate a verified story although `main` moved, when no path the move touched is one the story changes, lies under a protected path or is listed in `policy.verification_inputs` (list build manifests and lock files there, because a change to them can change what a story's checks mean). Nothing is rebased or verified again, so people working in parallel do not wait for each other. In exchange, two stories on different paths that only fail together reach `main`: run the checks on every push to `main` (`ci.md`), fix forward, and do not release while `main` is red. A ruleset that requires the branch to be up to date (`strict_required_status_checks_policy: true`, below) refuses such a merge at the provider, so choose one or the other.
- **Release branches.** Not on the default stack, which deploys Worker versions by ID. If another deployment platform must deploy from a branch, cut `release/<version>` from `main` after `sibyl release promote`. It is a projection of a release record: no pull requests target it, and fixes go to `main` first and are cherry-picked with a note naming the story. Do not turn it into a second integration branch.
- **Protection settings.** One active `main` ruleset has no bypass actor, requires a
  pull request with `required_approving_review_count: 0`, permits only squash
  (`allowed_merge_methods: [squash]`), blocks force pushes and deletion, and
  requires nonempty CI checks pinned to GitHub Actions `integration_id: 15368`
  with `strict_required_status_checks_policy: true` (branch up to date).
  No rule reserves main updates for a person or requires a human review.
  Repository merge settings allow only squash.
- **Release tags.** A separate active tag ruleset targets `v*` (`refs/tags/v*`),
  restricting creation, update and deletion. Its sole bypass is repository admin
  role. Agents leave release tags to the owner by rule.

## Enforced by

- Attempt branches and their worktrees: `sibyl dispatch start`, `sibyl deliver pr`, `sibyl deliver merge` (records the base and head).
- Direct pushes: the no-bypass main ruleset above, including the owner's login.
  Only a host or plan offering no rulesets uses an explicitly recorded fallback:
  retain the actual provider refusal, observe every expected check before merge
  and state that direct pushes remain unprotected.
- Actual settings: `sibyl platform inspect` reports protections and deviations.
- Nothing checks that a release branch stays a projection; review cherry-picks by hand.
