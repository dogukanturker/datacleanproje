import os
import subprocess
import sys
import time
from pathlib import Path

from dotenv import load_dotenv

from src.utils.logger import get_logger

log = get_logger()

CONTAINER = "ecommerce_dwh_db"


def run_module(module):
    subprocess.run([sys.executable, "-m", module], check=True)


def run_sql_file(path, salt=None):
    cmd = [
        "docker", "exec", "-i", CONTAINER,
        "psql", "-U", os.getenv("DB_USER"), "-d", os.getenv("DB_NAME"),
        "-P", "pager=off", "-v", "ON_ERROR_STOP=1",
    ]
    if salt:
        cmd += ["-v", f"salt={salt}"]
    with open(path, "rb") as f:
        result = subprocess.run(
            cmd, stdin=f, capture_output=True, text=True,
            encoding="utf-8", errors="replace",
        )
    if result.returncode != 0:
        log.error("SQL hatasi (%s):\n%s", path, result.stderr)
        raise SystemExit(1)
    return result.stdout


def step(name, func, *args):
    start = time.time()
    log.info(">>> %s", name)
    out = func(*args)
    log.info("<<< %s bitti (%.1f sn)", name, time.time() - start)
    return out


def main():
    load_dotenv()
    salt = os.getenv("PII_SALT")
    if not salt:
        log.error("PII_SALT bos, .env dosyasini kontrol et")
        raise SystemExit(1)

    for ddl in sorted(Path("sql/ddl").glob("*.sql")):
        step(f"Tablo kurulumu: {ddl.name}", run_sql_file, ddl)

    step("Bronze: siparisler", run_module, "src.extract.load_orders_bronze")
    step("Bronze: doviz kurlari", run_module, "src.extract.load_fx_rates")
    step("Silver: temizleme", run_sql_file, Path("sql/dml/03_load_silver.sql"), salt)
    step("Silver: gunluk kur", run_sql_file, Path("sql/dml/04_load_fx_daily.sql"))
    step("Gold: yildiz sema", run_sql_file, Path("sql/dml/05_load_gold.sql"))

    report = step("Kalite kontrolleri", run_sql_file, Path("sql/quality/01_checks.sql"))
    print(report)
    if "FAIL" in report:
        log.error("Kalite kontrolu BASARISIZ, hat durduruldu")
        raise SystemExit(1)
    log.info("Pipeline basariyla tamamlandi")


if __name__ == "__main__":
    main()