import os
from google.cloud import bigquery

PROJECT = "cosmetic-shop-funnel"   # your BigQuery project id
folder = r"C:\Users\vanes\Downloads\cosmetics_parquet"

client = bigquery.Client(project=PROJECT)
table_id = f"{PROJECT}.bronze.events"

job_config = bigquery.LoadJobConfig(
    source_format=bigquery.SourceFormat.PARQUET,
    write_disposition="WRITE_APPEND",
)

client.delete_table(table_id, not_found_ok=True)   # start clean if you re-run

for file in sorted(os.listdir(folder)):
    if file.endswith(".parquet"):
        with open(os.path.join(folder, file), "rb") as f:
            client.load_table_from_file(f, table_id, job_config=job_config).result()
        print(file, "loaded")

print("Rows:", client.get_table(table_id).num_rows)
