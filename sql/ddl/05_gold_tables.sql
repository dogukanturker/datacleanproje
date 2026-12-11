CREATE SCHEMA IF NOT EXISTS gold;

CREATE TABLE IF NOT EXISTS gold.dim_date (
    date_key     INT PRIMARY KEY,
    full_date    DATE NOT NULL UNIQUE,
    year         INT NOT NULL,
    quarter      INT NOT NULL,
    month        INT NOT NULL,
    month_name   TEXT NOT NULL,
    day_of_month INT NOT NULL,
    day_name     TEXT NOT NULL,
    is_weekend   BOOLEAN NOT NULL
);

CREATE TABLE IF NOT EXISTS gold.dim_product (
    product_key SERIAL PRIMARY KEY,
    stock_code  TEXT NOT NULL UNIQUE,
    description TEXT
);

CREATE TABLE IF NOT EXISTS gold.dim_customer (
    customer_key  INT PRIMARY KEY,
    customer_hash TEXT UNIQUE
);

CREATE TABLE IF NOT EXISTS gold.dim_country (
    country_key  SERIAL PRIMARY KEY,
    country_name TEXT NOT NULL UNIQUE
);

CREATE TABLE IF NOT EXISTS gold.fact_sales (
    sales_key      BIGSERIAL PRIMARY KEY,
    invoice_no     TEXT          NOT NULL,
    invoice_ts     TIMESTAMP     NOT NULL,
    date_key       INT           NOT NULL REFERENCES gold.dim_date (date_key),
    product_key    INT           NOT NULL REFERENCES gold.dim_product (product_key),
    customer_key   INT           NOT NULL REFERENCES gold.dim_customer (customer_key),
    country_key    INT           NOT NULL REFERENCES gold.dim_country (country_key),
    is_return      BOOLEAN       NOT NULL,
    quantity       INT           NOT NULL,
    unit_price_gbp NUMERIC(10,2) NOT NULL,
    revenue_gbp    NUMERIC(14,2) NOT NULL,
    revenue_eur    NUMERIC(14,2) NOT NULL,
    revenue_usd    NUMERIC(14,2) NOT NULL,
    revenue_try    NUMERIC(14,2) NOT NULL
);