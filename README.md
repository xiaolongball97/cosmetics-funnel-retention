# Cosmetics shop: funnel, retention and churn risk

**Question:** where do shoppers drop out, who comes back, and who is about to stop buying?
Built on 19.6M real events from a cosmetics e-commerce shop, Oct 2019 – Feb 2020.

> Status: SQL written and tested in DuckDB; being run in BigQuery now. Findings below are
> pending confirmation against the BigQuery run.

## Data

Kaggle, "eCommerce Events History in Cosmetics Shop" (REES46) — 5 monthly CSVs,
20,692,840 raw events. Columns: event_time, event_type, product_id, category_id,
category_code, brand, price, user_id, user_session.

## Pipeline

```
Kaggle CSVs  →  Parquet (all text)  →  bronze.events  →  silver.events  →  gold.*
                convert_to_parquet     load_to_bigquery   02_silver        03–06
```

- **bronze** — raw, every column STRING, nothing thrown away.
- **silver** — deduplicated, typed, brand nulls filled, heavy users flagged, DQ log.
- **gold** — sessions, orders, customers, then the funnel, cohort and churn tables.

## How to re-run

```bash
# once
gcloud auth login
gcloud auth application-default login
gcloud config set project cosmetic-shop-funnel
bq --location=EU mk -d bronze
bq --location=EU mk -d silver
bq --location=EU mk -d gold
pip install google-cloud-bigquery pandas pyarrow

# load
python notebooks/convert_to_parquet.py
python notebooks/load_to_bigquery.py

# transform, in order
bq query --use_legacy_sql=false --location=EU < sql/01_profile.sql
bq query --use_legacy_sql=false --location=EU < sql/02_silver.sql
bq query --use_legacy_sql=false --location=EU < sql/03_gold_core.sql
bq query --use_legacy_sql=false --location=EU < sql/04_funnel.sql
bq query --use_legacy_sql=false --location=EU < sql/05_retention.sql
bq query --use_legacy_sql=false --location=EU < sql/06_churn.sql

# all ten must PASS
bq query --use_legacy_sql=false --location=EU < sql/tests.sql
```

PowerShell doesn't support `<`. Use `Get-Content sql/02_silver.sql | bq query --use_legacy_sql=false --location=EU`.

## Findings

_To be written at step 10, once the BigQuery run confirms the figures._

## Data quality

See `docs/data_quality.md` — 42% of brands missing, session ids reused across days,
19% of purchasing sessions have no cart event, 131 negative prices.

## AI assistance

See `AI_LOG.md`.
