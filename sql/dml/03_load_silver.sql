BEGIN;

TRUNCATE silver.orders_clean;
TRUNCATE quarantine.orders_rejected;

CREATE TEMP TABLE tmp_checked ON COMMIT DROP AS
SELECT *,
  CASE
    WHEN COALESCE(invoice_date !~ '^[0-9]{4}-[0-9]{2}-[0-9]{2} [0-9]{2}:[0-9]{2}:[0-9]{2}$', TRUE) THEN 'INVALID_DATE'
    WHEN COALESCE(quantity !~ '^-?[0-9]+$', TRUE) THEN 'INVALID_QUANTITY'
    WHEN COALESCE(unit_price !~ '^-?[0-9]+([.][0-9]+)?$', TRUE) THEN 'INVALID_PRICE'
    WHEN quantity::int = 0 THEN 'ZERO_QUANTITY'
    WHEN unit_price::numeric <= 0 THEN 'NEGATIVE_OR_ZERO_PRICE'
    WHEN stock_code IN ('POST','DOT','M','BANK CHARGES','D','AMAZONFEE','CRUK') THEN 'NON_PRODUCT_STOCKCODE'
  END AS reason
FROM bronze.raw_orders;

CREATE TEMP TABLE tmp_final ON COMMIT DROP AS
SELECT invoice_no, stock_code, description, quantity, invoice_date, unit_price,
       customer_id, country, source_file, batch_id,
       COALESCE(
           reason,
           CASE WHEN ROW_NUMBER() OVER (
                    PARTITION BY invoice_no, stock_code, quantity, invoice_date, unit_price, customer_id
                    ORDER BY ingested_at) > 1
                THEN 'DUPLICATE_ROW' END
       ) AS reason
FROM tmp_checked;

INSERT INTO quarantine.orders_rejected
  (invoice_no, stock_code, description, quantity, invoice_date, unit_price,
   customer_id, country, rejection_reason, source_file, batch_id)
SELECT invoice_no, stock_code, description, quantity, invoice_date, unit_price,
       customer_id, country, reason, source_file, batch_id
FROM tmp_final
WHERE reason IS NOT NULL;

INSERT INTO silver.orders_clean
  (invoice_no, stock_code, description, quantity, invoice_ts, unit_price,
   customer_hash, country, is_return, source_file, batch_id)
SELECT invoice_no, stock_code, TRIM(description), quantity::int,
       invoice_date::timestamp, unit_price::numeric(10,2),
       CASE WHEN NULLIF(TRIM(customer_id), '') IS NULL THEN NULL
            ELSE encode(sha256(convert_to(TRIM(customer_id) || :'salt', 'UTF8')), 'hex') END,
       TRIM(country), invoice_no LIKE 'C%', source_file, batch_id
FROM tmp_final
WHERE reason IS NULL;

SELECT (SELECT COUNT(*) FROM bronze.raw_orders)      AS bronze,
       (SELECT COUNT(*) FROM silver.orders_clean)    AS silver,
       (SELECT COUNT(*) FROM quarantine.orders_rejected) AS karantina;

COMMIT;