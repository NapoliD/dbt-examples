# dbt_medallion — Warehouse-native Medallion Architecture

A complete dbt project showing Staging → Intermediate → Marts on a fictional e-commerce dataset. Uses sources, contracts, snapshots, exposures, custom macros, and a full test suite.

> ## ⚠️ Educational & academic use only
>
> All data in this project is **fictional**, generated with deterministic seeds. No client data, no real company data, no production data, no PII. This is teaching material, not a consulting deliverable. Distributed under Apache 2.0 AS IS. Full terms: [`../DISCLAIMER.md`](../DISCLAIMER.md).

---

## What this project shows

| Pattern | Where it lives | Why it matters |
|---|---|---|
| Source declarations + tests | `models/staging/_sources.yml` | Tests run on raw data before any transformation — catches bad data at the door |
| Staging layer (views) | `models/staging/stg_*.sql` | Light renames + casts only. One file per source table |
| Intermediate layer (ephemeral) | `models/intermediate/` | Reusable joins, never materialized — no schema pollution |
| Marts with **contracts** | `models/marts/core/dim_customers.sql` | `contract: enforced: true` — schema is part of the API |
| Cross-model `relationships` tests | `_sources.yml`, `_models.yml`, `_marts.yml` | FK integrity enforced in CI |
| `dbt_expectations` tests | `_models.yml` | Range checks, distribution assertions |
| Singular test | `tests/assert_payments_le_gross.sql` | Business invariant: total paid ≤ gross unless refunded |
| Type-2 SCD snapshot | `snapshots/scd_customers.sql` | History of country/email changes |
| Exposure | `models/marts/_marts.yml` | Documents the downstream finance dashboard — `dbt docs` shows the link |
| Custom schema macro | `macros/generate_schema_name.sql` | Dev/prod separation pattern every team rewrites |

---

## Architecture

```
┌──────────────┐    ┌──────────────┐    ┌──────────────────┐    ┌──────────────┐
│   SEEDS      │───▶│  STAGING     │───▶│  INTERMEDIATE    │───▶│   MARTS      │
│  (raw_*.csv) │    │  (views)     │    │  (ephemeral)     │    │  (tables)    │
│              │    │  rename+cast │    │  joins+rollups   │    │  contracts   │
└──────────────┘    └──────────────┘    └──────────────────┘    └──────────────┘
       │                   │                                            │
       │                   │                                            ▼
       │                   │                                    ┌──────────────┐
       │                   │                                    │  EXPOSURES   │
       │                   │                                    │  dashboards  │
       │                   │                                    └──────────────┘
       │                   │
       │                   ▼
       │           ┌──────────────┐
       │           │  SNAPSHOTS   │  (type-2 SCD history)
       │           │  (tables)    │
       │           └──────────────┘
       ▼
┌──────────────────────────────────────────────────────────────────────────────┐
│                           TESTS (run on every layer)                          │
│   unique · not_null · accepted_values · relationships · dbt_expectations      │
│                       + singular tests in tests/                              │
└──────────────────────────────────────────────────────────────────────────────┘
```

---

## Quick start (DuckDB, zero credentials)

```bash
pip install dbt-duckdb
cp profiles.yml.example profiles.yml   # or copy to ~/.dbt/profiles.yml
export DBT_PROFILES_DIR=.

dbt deps
dbt seed
dbt build
dbt docs generate && dbt docs serve
```

After `dbt build` finishes, you'll have:

- `dev.duckdb` with all seeds, staging views, marts tables, and the SCD snapshot
- All tests green (or red — the singular test catches business-rule violations)
- Docs site at `http://localhost:8080` showing the full DAG including the exposure

---

## Running on Snowflake / BigQuery / Redshift

Open `profiles.yml.example` — uncomment the block for your target. The SQL is portable; the only piece that might need adjusting is the explicit `decimal(12,2)` casts in `dim_customers.sql` (BigQuery uses `NUMERIC` instead).

| Adapter | Tweak needed |
|---|---|
| Snowflake | None — `decimal` works natively. Consider adding `query_tag` in profile. |
| BigQuery | Replace `::decimal(12,2)` with `cast(... as numeric)`. Partition `fct_daily_revenue` on `order_date`. |
| Redshift | Snapshot `strategy='check'` is supported. Add `dist`/`sort` keys via `config()` on marts. |
| Databricks SQL | Works as-is. Consider `+file_format: delta` in `dbt_project.yml`. |

---

## File tree

```
dbt_medallion/
├── README.md
├── dbt_project.yml
├── profiles.yml.example
├── packages.yml
├── seeds/
│   ├── raw_customers.csv         # 25 fictional customers
│   ├── raw_orders.csv            # 40 fictional orders
│   └── raw_payments.csv          # 38 fictional payments
├── models/
│   ├── staging/
│   │   ├── _sources.yml
│   │   ├── _models.yml
│   │   ├── stg_customers.sql
│   │   ├── stg_orders.sql
│   │   └── stg_payments.sql
│   ├── intermediate/
│   │   └── int_orders_with_payments.sql
│   └── marts/
│       ├── _marts.yml
│       ├── core/
│       │   ├── dim_customers.sql
│       │   └── fct_orders.sql
│       └── finance/
│           └── fct_daily_revenue.sql
├── snapshots/
│   └── scd_customers.sql
├── macros/
│   └── generate_schema_name.sql
└── tests/
    └── assert_payments_le_gross.sql
```

---

## Conventions enforced

1. **No `select *` in marts.** Every column is listed explicitly so contracts can enforce types.
2. **Every public model has `unique` + `not_null` on its PK.** Period.
3. **Staging is views, marts are tables, intermediate is ephemeral.** Set in `dbt_project.yml`, overridable per-model.
4. **Sources are tested too.** Bad raw data is a known knowable — test it at the door, not in the marts.
5. **Exposures are mandatory for anything downstream.** If a dashboard reads from a mart, that dashboard is in `_marts.yml`. Otherwise `dbt run --select +fct_daily_revenue` is dangerous (you don't know who's reading it).

---

## License & disclaimer

Apache 2.0 — see [`../LICENSE`](../LICENSE). Full educational-use terms in [`../DISCLAIMER.md`](../DISCLAIMER.md).
