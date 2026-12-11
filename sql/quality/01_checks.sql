SELECT check_name,
       bad_rows,
       CASE WHEN bad_rows = 0 THEN 'PASS' ELSE 'FAIL' END AS status
FROM (
    SELECT 'bronze = silver + karantina' AS check_name,
           ABS((SELECT COUNT(*) FROM bronze.raw_orders)
             - (SELECT COUNT(*) FROM silver.orders_clean)
             - (SELECT COUNT(*) FROM quarantine.orders_rejected))::numeric AS bad_rows

    UNION ALL
    SELECT 'silver satir sayisi = fact satir sayisi',
           ABS((SELECT COUNT(*) FROM silver.orders_clean)
             - (SELECT COUNT(*) FROM gold.fact_sales))::numeric

    UNION ALL
    SELECT 'silver ciro = fact ciro (GBP)',
           ABS((SELECT SUM(quantity * unit_price) FROM silver.orders_clean)
             - (SELECT SUM(revenue_gbp) FROM gold.fact_sales))

    UNION ALL
    SELECT 'fact tablosunda kopya satir yok',
           (SELECT COUNT(*) FROM (
                SELECT 1 FROM gold.fact_sales
                GROUP BY invoice_no, invoice_ts, product_key, customer_key, quantity, unit_price_gbp
                HAVING COUNT(*) > 1) t)::numeric

    UNION ALL
    SELECT 'iade faturasinda pozitif adet yok',
           (SELECT COUNT(*) FROM silver.orders_clean
            WHERE is_return AND quantity > 0)::numeric

    UNION ALL
    SELECT 'musteri hash uzunlugu 64 (ham numara sizmamis)',
           (SELECT COUNT(*) FROM silver.orders_clean
            WHERE customer_hash IS NOT NULL AND length(customer_hash) <> 64)::numeric

    UNION ALL
    SELECT 'kurlar pozitif',
           (SELECT COUNT(*) FROM silver.fx_rates_daily WHERE rate <= 0)::numeric
) checks
ORDER BY check_name;