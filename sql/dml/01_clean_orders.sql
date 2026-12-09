

CREATE OR REPLACE TABLE temiz_siparisler AS
SELECT
InvoiceNo, StockCode, TRIM(Description) AS Description,
CAST('1899-12-30' AS TIMESTAMP)
+ TO_DAYS(TRY_CAST(FLOOR(TRY_CAST(InvoiceDate AS DOUBLE)) AS INTEGER))
+ ((TRY_CAST(InvoiceDate AS DOUBLE) - FLOOR(TRY_CAST(InvoiceDate AS DOUBLE))) * INTERVAL '1 day') AS siparis_zamani,
CustomerID,
TRIM(Country) AS Country,
TRY_CAST(Quantity AS INTEGER) AS adet,
TRY_CAST(UnitPrice AS DECIMAL(10, 2)) AS birim_fiyat,
CASE
WHEN InvoiceNo LIKE 'C%' THEN 'iade'
WHEN TRY_CAST(Quantity AS DOUBLE) <= 0 OR TRY_CAST(UnitPrice AS DOUBLE) <= 0 THEN 'hatali_veya_sifir'
ELSE 'satis'
END AS kayit_tipi
FROM hamveri;
