# Deployment pattern — running dbt in production

This document describes **one proven pattern** for operating dbt in production: a Kubernetes pod backed by a GitHub repository, with deployments gated through GitHub Actions and a manual approval step.

It is **explanatory, not executable**. We deliberately do **not** ship Kubernetes manifests or GitHub Actions workflows in this repository — that would suggest "copy and run", which is not the purpose of this educational project. The patterns and the diagram are here so someone learning dbt knows what a real deployment looks like, and can design their own with appropriate adjustments for their stack.

> Educational reference only. This document does not represent any specific client implementation. See [`../DISCLAIMER.md`](../DISCLAIMER.md).

---

## The pattern at a glance

```
                                ┌─────────────────────────────┐
                                │     Developer (VSCode)      │
                                │  Edits models / schemas     │
                                └──────────────┬──────────────┘
                                               │ git push (feature branch)
                                               ▼
                  ┌──────────────────────────────────────────────────┐
                  │                  GitHub repository                │
                  │  Source of truth for: models, tests, configs      │
                  └──────────────┬───────────────────────────────────┘
                                 │
                                 │ Pull Request opened
                                 ▼
                  ┌──────────────────────────────────────────────────┐
                  │         GitHub Actions — CI (on PR)              │
                  │   1. dbt deps                                    │
                  │   2. dbt parse                                   │
                  │   3. dbt build --select state:modified+          │
                  │      (against an ephemeral dev schema)           │
                  │   4. dbt test                                    │
                  │   5. Comment results on PR                       │
                  └──────────────┬───────────────────────────────────┘
                                 │
                                 │ PR approved + merged to main
                                 ▼
                  ┌──────────────────────────────────────────────────┐
                  │       GitHub Actions — CD (on merge)             │
                  │   1. Build Docker image with the new code        │
                  │   2. Push to container registry                  │
                  │   3. Request approval (GitHub Environment)       │
                  └──────────────┬───────────────────────────────────┘
                                 │
                                 │ ⏸  Reviewer approves
                                 ▼
                  ┌──────────────────────────────────────────────────┐
                  │       GitHub Actions — Deploy                    │
                  │   1. Authenticate to cluster (OIDC)              │
                  │   2. Apply updated manifest                      │
                  │   3. Restart / re-trigger the dbt pod            │
                  └──────────────┬───────────────────────────────────┘
                                 │
                                 ▼
                  ┌──────────────────────────────────────────────────┐
                  │       Kubernetes cluster                          │
                  │   dbt runs as a scheduled CronJob:                │
                  │     dbt deps && dbt build && dbt docs generate    │
                  │   Secrets (warehouse creds) come from K8s Secret  │
                  │   Logs go to the platform's log aggregator        │
                  │   Metrics (build duration, fail rate) → dashboard │
                  └──────────────────────────────────────────────────┘
```

---

## Why this pattern works

### 1. Single source of truth

Every model, every test, every config lives in Git. There is no "edit prod through the dbt UI" path. Rollback is a `git revert`. Audit is `git log`. New hire onboarding is "clone the repo and read it."

### 2. Cheap, fast feedback on PRs

CI uses dbt's `state:modified+` selector against the manifest from `main` to **only rebuild what changed and what depends on it**. A 200-model project where a PR touches 3 models runs in seconds, not minutes. This is sometimes called "Slim CI".

CI runs against either:
- **Ephemeral schemas** in the same warehouse (e.g. `dbt_ci_<PR_NUMBER>`), or
- **A separate sandbox database** (cheaper, lower risk).

Either way, **production data is never modified by CI**.

### 3. Approval gate before any production change

GitHub Environments (`environments: production`) require a named reviewer to click ✅ before the deploy job proceeds. This makes it impossible for a merge to `main` to silently change production — there is always a human in the loop.

### 4. The pod is immutable; the schedule is declarative

The dbt pod runs as a `CronJob` — an ephemeral container that starts, runs `dbt build`, and exits. There is no long-running process to drift, no ssh-to-fix paradigm. If you need to change *what* runs, you change the manifest. If you need to change *how* it runs, you change the image.

### 5. Secrets never live in Git

Warehouse credentials, API keys, anything sensitive: stored as Kubernetes Secrets (or pulled from a vault), mounted into the pod at runtime as environment variables. The dbt `profiles.yml` references them via `{{ env_var('SNOWFLAKE_PASSWORD') }}`.

---

## The minimal moving parts

| Component | Role | Why it's needed |
|---|---|---|
| **GitHub repo** | Source of truth | Versioning, PR review, audit log |
| **GitHub Actions** | CI + CD orchestration | Free for most teams, native to where the code lives |
| **Container registry** | Stores the dbt image | Reproducible deploys |
| **Kubernetes cluster** | Runs the dbt pod | Scheduling, retries, log/metric integration |
| **K8s Secret / vault** | Holds warehouse credentials | Secrets out of Git |
| **CronJob** | Schedules dbt runs | Native batch primitive |
| **Log aggregator** (Loki, CloudWatch, etc.) | Captures pod output | Debugging without `kubectl logs` archaeology |
| **Dashboard** (Grafana, Datadog) | Build duration, fail rate | Operational visibility |

---

## Common variations

- **Airflow / Dagster / Argo Workflows** instead of CronJob — when you need fine-grained dependencies between dbt and other systems (Python jobs, reverse ETL, ML training).
- **ArgoCD** instead of GitHub Actions for the deploy step — for teams already doing GitOps for the rest of the platform.
- **dbt Cloud** instead of self-hosted K8s — same logical pattern, dbt Cloud provides the scheduler, logs, and notifications. Cost trade-off vs control trade-off.
- **A separate sandbox warehouse** for CI — cheaper than ephemeral schemas in prod, fully isolated.

---

## Things that look optional but aren't

1. **Slim CI from day 1.** Without `state:modified+`, CI either runs too slow (rebuilds everything) or too partial (only the touched model, missing downstream impact). Configure it before the project gets to 50 models.
2. **A `dbt build --select state:modified+` step in CI.** Not `dbt run` followed by `dbt test` — that lets bad data into the sandbox before tests catch it. `dbt build` interleaves model + test execution in DAG order.
3. **Schema/contract enforcement on marts.** A column rename upstream that silently breaks a downstream BI dashboard is the most common dbt incident in production. Contracts (`contract: enforced: true`) make those breaks visible at build time, not in Tableau at 9 AM.
4. **A documented rollback procedure.** "Revert the merge commit, re-run CD" — written down somewhere people can find it at 2 AM.

---

## What this document is NOT

- Not a copy-pasteable deployment.
- Not an endorsement of any specific vendor.
- Not the only way to operate dbt — see "Common variations" above.
- Not a security review of any specific implementation.

It's a reference of one pattern that works, written so that someone learning analytics engineering understands the operational shape of a real dbt deployment.

---

## License & disclaimer

Apache 2.0 — [`../LICENSE`](../LICENSE). Full educational-use terms: [`../DISCLAIMER.md`](../DISCLAIMER.md).
