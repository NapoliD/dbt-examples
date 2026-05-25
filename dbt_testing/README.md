# dbt_testing — Data Quality that doesn't ping at 1 AM

A reference of **every layer of testing dbt supports**, on a small fictional dataset (users + events). Read `models/_models.yml` top to bottom — it's structured as a tutorial.

> ## ⚠️ Educational & academic use only
>
> All data in this project is **fictional**. No client, real-company, or production data. No PII. Teaching material, not a consulting deliverable. Apache 2.0 AS IS. Full terms: [`../DISCLAIMER.md`](../DISCLAIMER.md).

---

## The five tiers of dbt tests

| Tier | What | Where | When to use |
|---|---|---|---|
| **1. Generic (built-in)** | `unique`, `not_null`, `accepted_values`, `relationships` | `_models.yml` | Always. On every PK and every FK. |
| **2. dbt_utils** | `accepted_range`, `equal_rowcount`, `at_least_one`, `not_empty_string` | `_models.yml` | When built-ins aren't expressive enough. |
| **3. dbt_expectations** | `expect_column_values_to_be_between`, `expect_column_values_to_match_regex`, distribution tests | `_models.yml` | For statistical / range / regex assertions. Heavy artillery. |
| **4. Singular** | Arbitrary SQL — fails if it returns rows | `tests/*.sql` | For business invariants that don't fit a column-level check. |
| **5. Unit tests** (dbt 1.8+) | Synthetic input → expected output | `_models.yml` `unit_tests:` block | For testing transformation **logic** without hitting the warehouse. Fast, deterministic. |

Plus **custom generic tests** — see `macros/test_email_format.sql` for the pattern.

---

## What this project demonstrates

```
seeds/users.csv ──▶ users_clean (view) ──┐
                                          ├─▶ user_revenue (table)
seeds/events.csv ────────────────────────┘
```

- **`users_clean`** — exhaustive column-level tests using all three test packages
- **`user_revenue`** — singular test + unit tests against synthetic input
- **Custom generic** — `email_format` macro under `macros/`
- **One test is `severity: warn`** so you can see how warnings differ from errors in the output

---

## Pedagogical "broken" data

The seeds contain **one intentional violation**: `bob@example.com` (free plan) has a purchase event. The singular test `tests/assert_paying_users_have_pro_or_enterprise_plan.sql` is **designed to fail** on the demo seeds — so a fresh `dbt build` shows the system catching a real business-rule violation.

To make the test pass, change bob's plan to `pro` in `seeds/users.csv` and re-run.

---

## Quick start

```bash
pip install dbt-duckdb
cp profiles.yml.example ~/.dbt/profiles.yml   # or: export DBT_PROFILES_DIR=.
dbt deps
dbt seed
dbt build                # one test will fail by design — read above
dbt test --select severity:warn   # list only the warning-level tests
```

---

## Output you'll see

```
$ dbt build

1 of 8 START seed file raw.users ............................... [RUN]
1 of 8 OK loaded seed file raw.users ........................... [INSERT 10]
...
6 of 8 PASS unique_users_clean_user_id ......................... [PASS]
7 of 8 FAIL 1 assert_paying_users_have_pro_or_enterprise_plan .. [FAIL 1]
8 of 8 WARN 1 assert_no_duplicate_emails_across_plans .......... [WARN 0]
```

That `FAIL 1` is the demo — comment out the failing row in seeds or fix the data to get a clean build.

---

## When to reach for each tier (rule of thumb)

- **Adding a column?** → at least one generic test on it.
- **Adding a foreign key?** → `relationships` test, no exceptions.
- **Range-bound numeric column?** → `dbt_utils.accepted_range` or `dbt_expectations.expect_column_values_to_be_between`.
- **Regex-validatable string?** → custom generic test in `macros/` (don't proliferate across `_models.yml`).
- **Business rule across two models?** → singular test in `tests/`.
- **Want to catch a transformation bug at parse time, no warehouse?** → unit test.

---

## Going further: Elementary for observability

This project ships with the Elementary package **commented out** in `packages.yml`. Uncomment it to add anomaly detection on row counts, freshness alerts, schema-change notifications, and a dashboard. Elementary is the de facto observability layer for dbt — once your test suite is solid, observability is the next layer.

---

## License & disclaimer

Apache 2.0 — [`../LICENSE`](../LICENSE). Full educational-use terms: [`../DISCLAIMER.md`](../DISCLAIMER.md).
