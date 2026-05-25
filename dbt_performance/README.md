# dbt_performance — Cost & Performance Optimization

Four materialization patterns, query tagging for spend attribution, and an operational macro that reports dbt-attributable spend from Snowflake's `ACCOUNT_USAGE`.

> ## ⚠️ Educational & academic use only
>
> Data is **fictional**. No client, real-company, or production data. No PII. Apache 2.0 AS IS. Full terms: [`../DISCLAIMER.md`](../DISCLAIMER.md).

---

## What this project shows

| Pattern | File | What it teaches |
|---|---|---|
| Full-refresh table + clustering + partitioning | `models/orders_table.sql` | When to choose `table`, how to set warehouse-specific knobs |
| Incremental merge + schema-change handling + sized warehouse | `models/orders_incremental_merge.sql` | `on_schema_change`, `snowflake_warehouse` per model |
| View — zero storage, query-time cost | `models/orders_view.sql` | The break-even rule of thumb (view vs table) |
| Materialized view | `models/orders_materialized_view.sql` | When auto-refresh beats dbt-orchestrated rebuilds |
| Query tagging via `on-run-start` | `macros/tag_session.sql` | Attribute warehouse spend back to dbt invocations |
| Cost attribution report | `macros/dbt_spend_last_7d.sql` | `dbt run-operation dbt_spend_last_7d` |

---

## The materialization decision matrix

```
Is the result queried more than 10×/day by humans or services?
├── No  ──▶ How expensive is the transformation?
│           ├── Cheap   ──▶ view
│           └── Expensive ──▶ table
└── Yes ──▶ Is the underlying data updated often?
            ├── No (daily/less)  ──▶ table (rebuild on schedule)
            ├── Hourly-ish       ──▶ incremental
            └── Real-time-ish    ──▶ materialized_view
```

---

## Query tagging — why it pays for itself in week 1

Without query tagging, your warehouse bill looks like this:

```
TRANSFORMING warehouse: $8,432 in March  ← what was it actually doing?
```

With the `tag_session()` macro running on every dbt invocation, you can answer:

```
$ dbt run-operation dbt_spend_last_7d

─── dbt spend, last 7 days ───
('dbt_performance',   1240, 28,  4.21,  0.31)
('dbt_medallion',     8917, 168, 12.40, 1.02)
```

That's:
- 1,240 queries from `dbt_performance`
- 28 invocations
- 4.21 warehouse-hours
- 0.31 cloud-services credits

**Cost attribution unlocks the right questions:** "why does `dbt_medallion` cost 3× what `dbt_performance` costs?" instead of "the bill went up, why?"

---

## Quick start

```bash
pip install dbt-duckdb
cp profiles.yml.example ~/.dbt/profiles.yml   # or: export DBT_PROFILES_DIR=.

dbt deps
dbt seed
dbt build

# On Snowflake, after a few days:
dbt run-operation dbt_spend_last_7d
```

---

## Warehouse-specific knobs cheat sheet

### Snowflake
| Config | Where | What |
|---|---|---|
| `snowflake_warehouse` | per model `config()` | Size up for heavy joins, down for simple selects |
| `cluster_by` | per model `config()` | Physical co-location for filter predicates |
| `query_tag` | session-level via `tag_session()` | Spend attribution |
| `automatic_clustering` | warehouse-side | Snowflake auto-reclusters; budget for it |

### BigQuery
| Config | Where | What |
|---|---|---|
| `partition_by` | per model `config()` | Real physical partitions, free pruning |
| `cluster_by` | per model `config()` | Sub-partition co-location |
| `labels` | per model `config()` | Job-level metadata for billing breakdowns |
| `maximum_bytes_billed` | profile | Hard cap per query — set this everywhere |

### Databricks
| Config | Where | What |
|---|---|---|
| `file_format: 'delta'` | per model or project | Always Delta in production |
| `liquid_clustering` (preview) | per model | Replaces ZORDER for newer workloads |
| `partition_by` | per model | Use sparingly — small files hurt more than scans help |

---

## Anti-patterns we've seen cost real money

1. **Default warehouse for everything.** A model that takes 30s on an XL would take 12 min on an XS — but that simple aggregation only needed XS. Default to XS, size up explicitly.
2. **Clustering on a high-cardinality key.** Snowflake will reclustering-thrash. Cluster on the filter you actually use (date, tenant), not the join key.
3. **`materialized_view` over a view that's queried 3 times a day.** You're paying for refresh on writes you don't read. Use `table` with a daily build instead.
4. **No `query_tag` until the bill arrives.** Set the macro on day 1. You can't attribute spend retroactively.
5. **Incremental without `on_schema_change`.** A new column upstream → silent build failure or worse, silent drop. Always set it explicitly.

---

## License & disclaimer

Apache 2.0 — [`../LICENSE`](../LICENSE). Full educational-use terms: [`../DISCLAIMER.md`](../DISCLAIMER.md).
