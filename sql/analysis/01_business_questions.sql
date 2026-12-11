-- S1: Aylık net ciro ve bir önceki aya göre büyüme
WITH aylik AS (
    SELECT d.year, d.month, SUM(f.revenue_gbp) AS ciro
    FROM gold.fact_sales f
    JOIN gold.dim_date d ON d.date_key = f.date_key
    GROUP BY d.year, d.month
)
SELECT year, month,
       ROUND(ciro, 0) AS ciro_gbp,
       ROUND(100 * (ciro - LAG(ciro) OVER (ORDER BY year, month))
                 / LAG(ciro) OVER (ORDER BY year, month), 1) AS buyume_yuzde
FROM aylik
ORDER BY year, month;

-- S2: En çok ciro getiren 10 ürün
SELECT p.stock_code, p.description,
       SUM(f.quantity) AS net_adet,
       ROUND(SUM(f.revenue_gbp), 0) AS ciro_gbp
FROM gold.fact_sales f
JOIN gold.dim_product p ON p.product_key = f.product_key
GROUP BY p.stock_code, p.description
ORDER BY ciro_gbp DESC
LIMIT 10;

-- S3: En çok ciro getiren 5 ülke ve toplam içindeki payı
SELECT k.country_name,
       ROUND(SUM(f.revenue_gbp), 0) AS ciro_gbp,
       ROUND(100 * SUM(f.revenue_gbp) / SUM(SUM(f.revenue_gbp)) OVER (), 1) AS pay_yuzde
FROM gold.fact_sales f
JOIN gold.dim_country k ON k.country_key = f.country_key
GROUP BY k.country_name
ORDER BY ciro_gbp DESC
LIMIT 5;

-- S4: İade oranı (iade tutarı / satış tutarı)
SELECT ROUND(SUM(revenue_gbp) FILTER (WHERE NOT is_return), 0)        AS satis_gbp,
       ROUND(ABS(SUM(revenue_gbp) FILTER (WHERE is_return)), 0)       AS iade_gbp,
       ROUND(100 * ABS(SUM(revenue_gbp) FILTER (WHERE is_return))
                 / SUM(revenue_gbp) FILTER (WHERE NOT is_return), 1)  AS iade_orani_yuzde
FROM gold.fact_sales;

-- S5: En değerli 10 müşteri (müşterisi bilinmeyen satırlar hariç)
SELECT f.customer_key,
       COUNT(DISTINCT f.invoice_no) FILTER (WHERE NOT f.is_return) AS fatura_sayisi,
       ROUND(SUM(f.revenue_gbp), 0) AS ciro_gbp
FROM gold.fact_sales f
WHERE f.customer_key <> 0
GROUP BY f.customer_key
ORDER BY ciro_gbp DESC
LIMIT 10;