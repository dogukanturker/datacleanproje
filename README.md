# E-commerce Data Warehouse (Medallion Architecture)

A multi-currency data warehouse built on PostgreSQL. It takes a raw e-commerce transactions file (541,909 rows), cleans it, quarantines bad records, converts revenue to four currencies, and exposes a star schema ready for analysis. The whole pipeline runs with a single command.

## Architecture

```mermaid
flowchart LR
    A[CSV: UCI Online Retail] --> B[(Bronze: raw_orders)]
    X[Frankfurter FX API] --> Y[(Bronze: raw_fx_rates)]
    B --> C[(Silver: orders_clean)]
    B --> Q[(Quarantine: orders_rejected)]
    Y --> H[(Silver: fx_rates_daily)]
    C --> G[(Gold: star schema)]
    H --> G
    G --> S[Analysis queries]
```

| Layer | Purpose |
|-------|---------|
| Bronze | Raw data exactly as received, all columns stored as text, with `source_file` and `batch_id` for lineage |
| Silver | Typed, cleaned, deduplicated data. Customer IDs are hashed (salted SHA-256) |
| Quarantine | Every rejected row is kept with a `rejection_reason`. Nothing is silently dropped |
| Gold | Star schema: `fact_sales` plus `dim_date`, `dim_product`, `dim_customer`, `dim_country` |

## Key design decisions

- **Grain:** one row in `fact_sales` is one invoice line. Every join to a dimension is one-to-one, so joins never multiply rows.
- **Idempotent loads:** bronze reloads delete by `source_file` and insert in one transaction. Silver and gold use `TRUNCATE` plus a full reload. Running the pipeline twice gives the same result.
- **Nothing is lost:** `bronze = silver + quarantine` is checked on every run (541,909 = 531,444 + 10,465).
- **Duplicates:** 5,260 exact duplicate invoice lines are detected with `ROW_NUMBER` and sent to quarantine as `DUPLICATE_ROW`, so revenue is not double counted.
- **PII protection:** raw customer IDs never reach silver or gold. They are hashed with a salt kept outside the code (`.env`).
- **Multi-currency:** revenue is stored in GBP, EUR, USD and TRY. Daily rates come from the Frankfurter API. Weekends and holidays reuse the previous available rate, flagged with `is_filled`.
- **Unknown customers:** rows without a customer ID map to a dedicated "unknown" customer (key 0) instead of being dropped.

## Data quality checks

Seven automated SQL checks run at the end of every pipeline run. The pipeline fails if any check fails (quality gate):

- bronze = silver + quarantine row count
- silver row count = fact row count
- silver revenue = fact revenue
- no duplicate rows in the fact table
- no positive quantities on return invoices
- hashed customer IDs have the expected length (no raw IDs leaked)
- exchange rates are positive

## Tech stack

PostgreSQL 16 (Docker), Python (pandas, SQLAlchemy, psycopg2), SQL (CTEs, window functions, conditional aggregation), Git/GitHub.

## How to run

```bash
# 1. Start the database
docker compose up -d

# 2. Create a virtual environment and install dependencies
python -m venv .venv
source .venv/Scripts/activate        # Windows Git Bash (Linux/macOS: source .venv/bin/activate)
pip install -r requirements.txt

# 3. Create a .env file with DB_HOST, DB_PORT, DB_NAME, DB_USER, DB_PASS, PII_SALT
# 4. Put the dataset at data/raw/online_retail.csv  (UCI Online Retail)

# 5. Run the whole pipeline
python -m src.pipeline.run_pipeline
```

A full run takes about 45 seconds and ends with the quality check report.

## Example analysis

`sql/analysis/01_business_questions.sql` answers five business questions on the gold layer. Findings:

- Revenue peaks in November (about £1.43M) because of pre-Christmas demand.
- The UK generates 84.7% of revenue; the next four countries together contribute about 9%.
- The return rate is 4.7% of sales value.
- The top three customers alone bring in roughly £728K, which shows how dependent revenue is on a few wholesale buyers.
- December 2011 looks like a 69% drop, but the data stops on 9 December, so the month is incomplete.

## Project structure

```
sql/ddl/        table definitions for every layer
sql/dml/        load logic (silver, daily FX table, gold)
sql/quality/    data quality checks
sql/analysis/   business questions
src/extract/    Python loaders (orders CSV, FX API)
src/pipeline/   single-command pipeline runner
docs/           architecture notes
```

## Dataset

[UCI Online Retail](https://archive.ics.uci.edu/dataset/352/online+retail): transactions of a UK-based online gift retailer between 01/12/2010 and 09/12/2011.