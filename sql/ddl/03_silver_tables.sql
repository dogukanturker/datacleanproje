CREATE TABLE IF NOT EXISTS silver.orders_clean (
    invoice_no    TEXT,
    stock_code    TEXT,
    description   TEXT,
    quantity      INT,
    invoice_ts    TIMESTAMP,
    unit_price    NUMERIC(10,2),
    customer_hash TEXT,
    country       TEXT,
    is_return     BOOLEAN,
    source_file   TEXT,
    batch_id      TEXT,
    cleaned_at    TIMESTAMP DEFAULT now()
);

CREATE TABLE IF NOT EXISTS quarantine.orders_rejected (
    invoice_no       TEXT,
    stock_code       TEXT,
    description      TEXT,
    quantity         TEXT,
    invoice_date     TEXT,
    unit_price       TEXT,
    customer_id      TEXT,
    country          TEXT,
    rejection_reason TEXT,
    source_file      TEXT,
    batch_id         TEXT,
    rejected_at      TIMESTAMP DEFAULT now()
);