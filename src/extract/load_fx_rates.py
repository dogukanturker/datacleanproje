import json
import os
import urllib.request
from datetime import date, timedelta

from dotenv import load_dotenv
from sqlalchemy import create_engine, text
from sqlalchemy.engine import URL

from src.utils.logger import get_logger

log = get_logger()

START = date(2010, 11, 26)
END = date(2011, 12, 12)
STEP_DAYS = 60
BASE = "GBP"
QUOTES = "EUR,USD,TRY"
API = "https://api.frankfurter.dev/v1/{start}..{end}?base={base}&symbols={quotes}"


def get_engine():
    load_dotenv()
    url = URL.create(
        "postgresql+psycopg2",
        username=os.getenv("DB_USER"),
        password=os.getenv("DB_PASS"),
        host=os.getenv("DB_HOST"),
        port=int(os.getenv("DB_PORT")),
        database=os.getenv("DB_NAME"),
    )
    return create_engine(url)


def fetch_range(start, end):
    url = API.format(start=start, end=end, base=BASE, quotes=QUOTES)
    with urllib.request.urlopen(url, timeout=30) as resp:
        return json.load(resp)["rates"]


def fetch_all():
    rows = []
    chunk_start = START
    while chunk_start <= END:
        chunk_end = min(chunk_start + timedelta(days=STEP_DAYS - 1), END)
        rates = fetch_range(chunk_start, chunk_end)
        for day, quotes in rates.items():
            for code, rate in quotes.items():
                rows.append(
                    {"rate_date": day, "base": BASE, "quote": code, "rate": rate}
                )
        chunk_start = chunk_end + timedelta(days=1)
    return rows


def load_fx():
    rows = fetch_all()
    log.info("API'den %s kur satiri alindi", len(rows))
    sql = text(
        """
        INSERT INTO bronze.raw_fx_rates
            (rate_date, base_currency, quote_currency, rate)
        VALUES (:rate_date, :base, :quote, :rate)
        ON CONFLICT (rate_date, base_currency, quote_currency)
        DO UPDATE SET rate = EXCLUDED.rate, ingested_at = now()
        """
    )
    with get_engine().begin() as conn:
        conn.execute(sql, rows)
    log.info("Kurlar bronze.raw_fx_rates tablosuna yazildi")


if __name__ == "__main__":
    load_fx()