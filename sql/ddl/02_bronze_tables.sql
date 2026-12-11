CREATE TABLE IF NOT EXISTS bronze.raw_orders (
    invoice_no   TEXT,
    stock_code   TEXT,
    description  TEXT,
    quantity     TEXT,
    invoice_date TEXT,
    unit_price   TEXT,
    customer_id  TEXT,
    country      TEXT,
    ingested_at  TIMESTAMP DEFAULT now(),
    source_file  TEXT,
    batch_id     TEXT
);