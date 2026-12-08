import os, zipfile
import pandas as pd

src = r"C:\Users\vanes\Downloads\archive(3).zip"   # the Kaggle download
out = r"C:\Users\vanes\Downloads\cosmetics_parquet"
os.makedirs(out, exist_ok=True)

with zipfile.ZipFile(src) as z:
    for name in z.namelist():
        if name.endswith(".csv"):
            df = pd.read_csv(z.open(name), dtype=str)   # keep everything raw as text
            df.to_parquet(os.path.join(out, os.path.basename(name)[:-4] + ".parquet"), index=False)
            del df
