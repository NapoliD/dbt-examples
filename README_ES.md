# dbt Examples — Analytics Engineering en el Warehouse

Patrones de dbt listos para producción en cuatro sub-proyectos enfocados: modelado medallion, testing de calidad de datos, estrategias incrementales y optimización de performance y costos.

> ## ⚠️ Uso educativo y académico exclusivamente
>
> Este repositorio se publica **exclusivamente con fines educativos, académicos y demostrativos**.
>
> - **Todos los datos son ficticios** — generados de forma programática con semillas determinísticas. Ningún dato de clientes, empresas reales, sistemas productivos ni PII.
> - **El código es material de enseñanza**, no es un entregable de consultoría, no es una implementación para un cliente, no es configuración optimizada para producción.
> - **Sin garantías** — distribuido bajo Apache 2.0 TAL CUAL. Quien use este código en un entorno real lo hace bajo su propia responsabilidad.
> - **No se incluye información confidencial** de clientes, socios ni terceros.
>
> Términos legales completos: ver [`DISCLAIMER.md`](./DISCLAIMER.md) y [`LICENSE`](./LICENSE).

---

## Por qué existe este repo

dbt es el estándar de facto para transformaciones dentro del warehouse moderno (Snowflake, BigQuery, Redshift, Databricks SQL, DuckDB). Estos ejemplos espejan lo que un equipo de analytics engineering pone realmente en producción — no son notebooks de juguete.

Cada sub-proyecto es un proyecto dbt auto-contenido que corre out of the box sobre **DuckDB** (sin credenciales), y está documentado para portarlo a Snowflake / BigQuery / Redshift / Databricks.

---

## Sub-proyectos

| Proyecto | Tema | Qué demuestra |
|---|---|---|
| [`dbt_medallion`](./dbt_medallion) | Staging → Intermediate → Marts | Sources, contracts, snapshots, exposures, macros, medallion warehouse-native |
| [`dbt_testing`](./dbt_testing) | Calidad de datos que no avisa a la 1 AM | Generic + singular tests, dbt-expectations, unit tests (dbt 1.8+), patrones Elementary |
| [`dbt_incremental`](./dbt_incremental) | Estrategias incrementales comparadas | `merge` vs `insert_overwrite` vs `append` vs `microbatch` (1.9), backfills seguros, late-arriving data |
| [`dbt_performance`](./dbt_performance) | Optimización de costos y performance | Elección de materialización, clustering, query tagging, monitoreo de spend con metadata |

---

## Quick start (sin credenciales)

```bash
# Requiere Python 3.10+
pip install dbt-duckdb

cd dbt_medallion
dbt deps
dbt seed
dbt build
dbt docs generate && dbt docs serve
```

Cada sub-proyecto incluye un `profiles.yml.example` apuntando a un archivo local de DuckDB. Para correr sobre Snowflake / BigQuery / Redshift, copiá ese archivo a `~/.dbt/profiles.yml` y reemplazá el bloque del adapter — las instrucciones están dentro del README de cada sub-proyecto.

---

## Matriz de adapters probados

| Adapter | Estado | Notas |
|---|---|---|
| DuckDB | ✅ Default de los ejemplos | Cero credenciales, corre en CI |
| Snowflake | ✅ Documentado | Los ejemplos de performance incluyen patrones específicos de Snowflake |
| BigQuery | ✅ Documentado | Los ejemplos de microbatch incluyen recomendaciones de partition/cluster |
| Redshift | ✅ Documentado | Notas sobre limitaciones de `merge` en Redshift |
| Databricks SQL | ✅ Compatible | Combina naturalmente con el repo hermano `databricks-examples` |

---

## Convenciones del repositorio

- **Un proyecto = un tema.** Sin imports cruzados entre sub-proyectos.
- **Los seeds son determinísticos.** La data ficticia se genera con seeds fijos para que los resultados sean reproducibles.
- **Cada modelo tiene `description`.** Si `dbt docs generate` muestra blancos, es un bug.
- **Cada modelo público tiene al menos un `not_null` y un `unique` sobre su clave primaria.** Sin excepciones.
- **CI nunca corre `dbt run` — siempre `dbt build`.** Porque los tests no son opcionales.

---

## Cómo se opera dbt en producción

¿Querés saber cómo un equipo real corre dbt en producción (Kubernetes, GitHub Actions, approval gates)? Ver [`docs/DEPLOYMENT_PATTERN.md`](./docs/DEPLOYMENT_PATTERN.md) — explicativo, no ejecutable.

---

## Licencia

Apache 2.0 — ver [LICENSE](./LICENSE).

---

## Sobre nosotros

Construido por [Napoli Data](https://napolidata.com) — Data & AI Engineering. Publicamos en abierto lo que otros cobran. Si esto lo regalamos, imaginá lo que hacemos bajo contrato.

Repo hermano (Lakehouse / PySpark): [`databricks-examples`](https://github.com/NapoliD/databricks-examples)
