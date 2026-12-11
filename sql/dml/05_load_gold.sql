BEGIN;

TRUNCATE gold.fact_sales, gold.dim_date, gold.dim_product,
         gold.dim_customer, gold.dim_country RESTART IDENTITY;

-- Tarih boyutu: ilk fatura gününden sonuncuya her gün
WITH days AS (
    SELECT gs::date AS d
    FROM generate_series(
        (SELECT MIN(invoice_ts)::date FROM silver.orders_clean),
        (SELECT MAX(invoice_ts)::date FROM silver.orders_clean),
        interval '1 day') AS gs
)
INSERT INTO gold.dim_date
    (date_key, full_date, year, quarter, month, month_name, day_of_month, day_name, is_weekend)
SELECT to_char(d, 'YYYYMMDD')::int, d,
       EXTRACT(YEAR FROM d)::int, EXTRACT(QUARTER FROM d)::int, EXTRACT(MONTH FROM d)::int,
       trim(to_char(d, 'FMMonth')), EXTRACT(DAY FROM d)::int,
       trim(to_char(d, 'FMDay')), EXTRACT(ISODOW FROM d) IN (6, 7)
FROM days;

-- Ürün boyutu: her stok kodu için en sık kullanılan açıklama
INSERT INTO gold.dim_product (stock_code, description)
SELECT stock_code, description
FROM (
    SELECT stock_code, description,
           ROW_NUMBER() OVER (
               PARTITION BY stock_code
               ORDER BY (description IS NULL), COUNT(*) DESC, description) AS rn
    FROM silver.orders_clean
    GROUP BY stock_code, description
) t
WHERE rn = 1;

-- Müşteri boyutu: 0 = bilinmeyen müşteri, diğerleri sıra numarası
INSERT INTO gold.dim_customer (customer_key, customer_hash) VALUES (0, NULL);

INSERT INTO gold.dim_customer (customer_key, customer_hash)
SELECT ROW_NUMBER() OVER (ORDER BY customer_hash), customer_hash
FROM (SELECT DISTINCT customer_hash
      FROM silver.orders_clean
      WHERE customer_hash IS NOT NULL) c;

-- Ülke boyutu
INSERT INTO gold.dim_country (country_name)
SELECT DISTINCT country FROM silver.orders_clean ORDER BY country;

SELECT (SELECT COUNT(*) FROM gold.dim_date)     AS gun,
       (SELECT COUNT(*) FROM gold.dim_product)  AS urun,
       (SELECT COUNT(*) FROM gold.dim_customer) AS musteri,
       (SELECT COUNT(*) FROM gold.dim_country)  AS ulke;

-- Fact tablosu: 1 satır = 1 fatura satırı
INSERT INTO gold.fact_sales
    (invoice_no, invoice_ts, date_key, product_key, customer_key, country_key,
     is_return, quantity, unit_price_gbp,
     revenue_gbp, revenue_eur, revenue_usd, revenue_try)
SELECT s.invoice_no, s.invoice_ts,
       to_char(s.invoice_ts, 'YYYYMMDD')::int,
       p.product_key,
       COALESCE(c.customer_key, 0),
       k.country_key,
       s.is_return, s.quantity, s.unit_price,
       ROUND(s.quantity * s.unit_price, 2),
       ROUND(s.quantity * s.unit_price * eur.rate, 2),
       ROUND(s.quantity * s.unit_price * usd.rate, 2),
       ROUND(s.quantity * s.unit_price * try.rate, 2)
FROM silver.orders_clean s
JOIN gold.dim_product p          ON p.stock_code = s.stock_code
LEFT JOIN gold.dim_customer c    ON c.customer_hash = s.customer_hash
JOIN gold.dim_country k          ON k.country_name = s.country
JOIN silver.fx_rates_daily eur   ON eur.rate_date = s.invoice_ts::date AND eur.currency = 'EUR'
JOIN silver.fx_rates_daily usd   ON usd.rate_date = s.invoice_ts::date AND usd.currency = 'USD'
JOIN silver.fx_rates_daily try   ON try.rate_date = s.invoice_ts::date AND try.currency = 'TRY';

-- Mutabakat: fact, silver ile aynı satır ve ciro sayısında olmalı
SELECT (SELECT COUNT(*) FROM silver.orders_clean)                      AS silver_satir,
       (SELECT COUNT(*) FROM gold.fact_sales)                          AS fact_satir,
       (SELECT SUM(quantity * unit_price) FROM silver.orders_clean)    AS silver_ciro_gbp,
       (SELECT SUM(revenue_gbp) FROM gold.fact_sales)                  AS fact_ciro_gbp;


COMMIT;