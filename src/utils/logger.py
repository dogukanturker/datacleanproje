import logging
from pathlib import Path

def get_logger(name="pipeline"):
    logger = logging.getLogger(name)
    if logger.handlers:
        return logger

    logger.setLevel(logging.INFO)
    fmt = logging.Formatter("%(asctime)s | %(levelname)s | %(message)s")

    Path("logs").mkdir(exist_ok=True)

    console = logging.StreamHandler()
    console.setFormatter(fmt)

    file = logging.FileHandler("logs/pipeline.log", encoding="utf-8")
    file.setFormatter(fmt)

    logger.addHandler(console)
    logger.addHandler(file)
    return logger