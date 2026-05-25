# dbt_incremental — Four strategies, side by side

The same input data, materialized four different ways. Each model includes a docstring at the top explaining **when to use it, when not to, and which warehouses support it**.

> ## ⚠️ Educational & academic use only
>
> Data is **fictional**, generated with deterministic seeds. No client/real/production data, no PII. Apache 2.0 AS IS. Full terms: [`../DISCLAIMER.md`](../DISCLAIMER.md).

---

## Strategies at a glance

| Strategy | Cost | Handles updates | Backfill | Best for |
|---|---|---|---|---|
| `append` | 💰 cheapest | ❌ no | ❌ manual delete first | Pure event logs, append-only sources |
| `merge` | 💰💰 medium | ✅ yes | ⚠️ wide lookback OK | Default for most ELT pipelines |
| `insert_overwrite` | 💰 cheap at scale | ✅ within partition | ✅ partition-aligned | High volume, time-partitioned data |
| `microbatch` (1.9+) | 💰 cheap at scale | ✅ yes | ✅ first-class | Time-series, dbt 1.9+, backfill-heavy |

---

## Decision tree

```
Does the source emit duplicates or updates?
├── No  ──▶ append
└── Yes ──▶ Volume > 10M rows/day?
            ├── No  ──▶ merge
            └── Yes ──▶ Data is time-partitioned?
                        ├── No  ──▶ merge (and reconsider your design)
                        ├── Yes, on dbt 1.9+ ──▶ microbatch
                        └── Yes, on dbt 1.8- ──▶ insert_overwrite
```

---

## Quick start

```bash
pip install dbt-duckdb
cp profiles.yml.example ~/.dbt/profiles.yml   # or: export DBT_PROFILES_DIR=.

dbt deps
dbt seed
dbt build            # first run: all four models do a full refresh

# Now add new data to seeds/raw_events.csv (a new day's worth), then:
dbt build            # see only new rows / updated partitions get processed
dbt run-operation benchmark_strategies
```

---

## Backfill cookbook

### `merge`
```bash
# Just run with a wider lookback. Edit the model's `where` clause or use --vars.
dbt run --select events_merge --full-refresh
```

### `insert_overwrite`
```bash
# Replace specific partitions by adjusting the filter and using --full-refresh
# scoped to those days. The cleanest way is to add a `partitions` vars block:
dbt run --select events_insert_overwrite --vars '{"backfill_start": "2024-06-01", "backfill_end": "2024-06-30"}'
```

### `microbatch` (1.9+)
```bash
# First-class CLI support — this is the whole reason microbatch exists:
dbt run --select events_microbatch --event-time-start 2024-06-01 --event-time-end 2024-06-30
```

---

## Warehouse cheat sheet

| Warehouse | append | merge | insert_overwrite | microbatch |
|---|---|---|---|---|
| Snowflake | ✅ | ✅ default | ⚠️ use `delete+insert` | ✅ |
| BigQuery | ✅ | ✅ | ✅ native | ✅ |
| Databricks | ✅ | ✅ default | ✅ native | ✅ |
| Redshift | ✅ | ⚠️ recent, has caveats | ❌ not supported | ⚠️ limited |
| DuckDB | ✅ | ✅ | ⚠️ approximated | ✅ |
| Postgres | ✅ | ✅ | ❌ | ✅ |

---

## Common pitfalls (we've seen all of these in production)

1. **Using `append` with a retried source** — duplicates compound silently until someone notices revenue numbers are double. Always check what guarantees the upstream system provides.
2. **`merge` with a `unique_key` that's not actually unique** — silent overwrites of valid rows. Add a `unique` test on that column, no exceptions.
3. **`insert_overwrite` with a low-cardinality partition column** — replacing a year-long partition because you got one late record. Choose partition granularity carefully.
4. **`microbatch` without `event_time` being truly monotonic** — late-arriving events outside the lookback window get lost. Configure `lookback` based on actual data, not optimism.

---

## License & disclaimer

Apache 2.0 — [`../LICENSE`](../LICENSE). Full educational-use terms: [`../DISCLAIMER.md`](../DISCLAIMER.md).
