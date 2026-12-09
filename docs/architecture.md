# Mimari notlarım

## Belirteçler
- Net ciro = satışlar,iadeler vb durumların harf içeriklerine göre filtrelenmiş ya da negatif tutarları dahil kapsamlı hesaplanmış varyasyonunu içerir
- CustomerID boş olan satırlar ciroya girer, müşteri "bilinmiyor" olarak işaretlenir.
- Kur için siparişin tarihi alınır.

## Granularity yani 1 satır temsili
fact_sales'te 1 satır = 1 fatura satırı. Aynı fatura tekrarı olsa bile işlem başı fatura olduğu için kalır.

## Katmanlar
- Raw: indirilen CSV ve API cavabı
- Bronze: ham veri PostgreSQL'e olduğu gibi yüklenir.
- Silver: temizlenmiş veri; bozuk satırlar quarantine'e
- Gold: raporlamaya hazır star schema

## Star schema

fact_sales: sales_sk (PK), invoice_no, stock_code, date_sk (FK), product_sk (FK),
customer_sk (FK), currency_sk (FK), quantity INT, unit_price NUMERIC(12,2),
line_amount_gbp, line_amount_usd, line_amount_try NUMERIC(12,2), is_cancelled BOOLEAN

dim_date: date_sk (PK), full_date, day, month, quarter, year, is_weekend

dim_product: product_sk (PK), stock_code, description

dim_customer (SCD2): customer_sk (PK), customer_hash, country, valid_from, valid_to, is_current

dim_currency: currency_sk (PK), rate_date, base_currency, target_currency, rate NUMERIC

## Karantina
- UnitPrice <= 0 -> NEGATIVE_OR_ZERO_PRICE
- Quantity = 0 -> ZERO_QUANTITY
- POST, DOT, M, BANK CHARGES, D, AMAZONFEE, CRUK -> NON_PRODUCT_STOCKCODE
- Tarih okunamıyorsa -> INVALID_DATE

## Idempotency
- Bronze orders: aynı source_file önce silinir, sonra yeniden yüklenir
- Bronze FX: ON CONFLICT DO UPDATE
- Silver: her çalışmada tablo boşaltılıp yeniden doldurulur
- Gold: dim'lerde ON CONFLICT, fact'te ilgili tarih aralığı silinip yeniden yazılır