BEGIN;

TRUNCATE silver.fx_rates_daily;

INSERT INTO silver.fx_rates_daily (rate_date, currency, rate, is_filled)
SELECT d::date, c.quote_currency, r.rate, r.rate_date <> d::date
FROM generate_series(
        (SELECT MIN(invoice_ts)::date FROM silver.orders_clean),
        (SELECT MAX(invoice_ts)::date FROM silver.orders_clean),
        interval '1 day') AS d
CROSS JOIN (SELECT DISTINCT quote_currency FROM bronze.raw_fx_rates) AS c
CROSS JOIN LATERAL (
    SELECT b.rate_date, b.rate
    FROM bronze.raw_fx_rates b
    WHERE b.quote_currency = c.quote_currency
      AND b.rate_date <= d::date
    ORDER BY b.rate_date DESC
    LIMIT 1
) AS r;

COMMIT;