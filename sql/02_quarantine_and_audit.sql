CREATE OR REPLACE TABLE karantina_siparisleri AS
SELECT *, CASE
WHEN adet <= 0 OR birim_fiyat <= 0 THEN 'NEGATIF_YADA_SIFIR_MIKTAR_VEYA_FIYAT'
WHEN StockCode IN ('POST', 'DOT', 'M', 'BANK CHARGES', 'D', 'AMAZONFEE', 'CRUK') THEN 'NON_PRODUCT_STOCKCODE'
ELSE 'OTHER_RULE'
END AS karantina_nedeni
FROM temiz_siparisler
WHERE kayit_tipi = 'hatali_veya_sifir'
OR StockCode IN ('POST', 'DOT', 'M', 'BANK CHARGES', 'D', 'AMAZONFEE', 'CRUK');
