import os
import uuid
from pathlib import Path
import pandas as pd
from dotenv import load_dotenv
from sqlalchemy import create_engine, text
from sqlalchemy.engine import URL

from src.utils.logger import get_logger

log = get_logger()

CSV_PATH = Path("data/raw/online_retail.csv")
CHUNK_SIZE = 50000

COLUMN_MAP = {
    "InvoiceNo": "invoice_no",
    "StockCode": "stock_code",
    "Description": "description",
    "Quantity": "quantity",
    "InvoiceDate": "invoice_date",
    "UnitPrice": "unit_price",
    "CustomerID": "customer_id",
    "Country": "country",
}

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

def load_orders(csv_path=CSV_PATH):
    source_file = csv_path.name
    batch_id = uuid.uuid4().hex
    total = 0

    try:
        engine = get_engine()
        with engine.begin() as conn:
            silinen = conn.execute(
                text("DELETE FROM bronze.raw_orders WHERE source_file = :f"),
                {"f": source_file},
            ).rowcount
            log.info(f"Eski kayıtlar silindi: {silinen}")

            for chunk in pd.read_csv(csv_path, dtype=str, chunksize=CHUNK_SIZE):
                chunk = chunk.rename(columns=COLUMN_MAP)
                chunk["source_file"] = source_file
                chunk["batch_id"] = batch_id
                chunk.to_sql(
                    "raw_orders", conn, schema="bronze", if_exists="append", index=False
                )
                total += len(chunk)
                log.info(f"{total} satır yüklendi")
    except FileNotFoundError:
        log.error(f"Dosya bulunamadı: {csv_path}")
        raise
    except Exception as e:
        log.error(f"Yükleme hatası: {e}")
        raise

    log.info(f"Bitti. Toplam {total} satır, batch_id={batch_id}")


if __name__ == "__main__":
    load_orders()