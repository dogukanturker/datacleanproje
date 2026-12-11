CREATE TABLE IF NOT EXISTS bronze.raw_fx_rates (
    rate_date      DATE          NOT NULL,
    base_currency  CHAR(3)       NOT NULL,
    quote_currency CHAR(3)       NOT NULL,
    rate           NUMERIC(12,6) NOT NULL,
    source         TEXT          NOT NULL DEFAULT 'frankfurter',
    ingested_at    TIMESTAMP     NOT NULL DEFAULT now(),
    PRIMARY KEY (rate_date, base_currency, quote_currency)
);

CREATE TABLE IF NOT EXISTS silver.fx_rates_daily (
    rate_date DATE          NOT NULL,
    currency  CHAR(3)       NOT NULL,
    rate      NUMERIC(12,6) NOT NULL,
    is_filled BOOLEAN       NOT NULL,
    PRIMARY KEY (rate_date, currency)
);