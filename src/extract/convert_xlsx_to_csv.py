import pandas as pd

girdi = "data/raw/onlineretail.xlsx"
cikti = "data/raw/online_retail.csv"

df = pd.read_excel(girdi, dtype=str)
df.to_csv(cikti, index=False, encoding="utf-8")

print(len(df), "Satır yazıldı")