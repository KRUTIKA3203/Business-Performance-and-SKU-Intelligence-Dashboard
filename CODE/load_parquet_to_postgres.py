import pandas as pd
from sqlalchemy import create_engine
import glob

# =============================
# PostgreSQL connection
# =============================
engine = create_engine(
    "postgresql://postgres:password@localhost:5432/fmcg_sales_db"
)

# =============================
# Read all parquet files
# =============================
parquet_files = glob.glob("batch_MI-006_*.parquet")

print("Files found:", parquet_files)

for file in parquet_files:
    print(f"\nReading {file}")

    # Read parquet file
    df = pd.read_parquet(file)

    # -----------------------------
    # Standardize column names
    # -----------------------------
    df.columns = df.columns.str.lower()

    # -----------------------------
    # Rename columns to match PostgreSQL
    # -----------------------------
    df = df.rename(columns={
        "date": "sale_date",
        "delivered_qty": "delivery_qty"
    })

    # -----------------------------
    # Fix data types
    # -----------------------------
    # Convert 0/1 to Boolean
    df["promotion_flag"] = df["promotion_flag"].astype(bool)

    # Ensure date type
    df["sale_date"] = pd.to_datetime(df["sale_date"]).dt.date

    # -----------------------------
    # Reorder columns (important)
    # -----------------------------
    df = df[
        [
            "sale_date",
            "sku",
            "brand",
            "segment",
            "category",
            "channel",
            "region",
            "pack_type",
            "price_unit",
            "promotion_flag",
            "delivery_days",
            "stock_available",
            "delivery_qty",
            "units_sold"
        ]
    ]

    # Debug: check final columns
    print("Final columns:", list(df.columns))

    # -----------------------------
    # Load into PostgreSQL
    # -----------------------------
    df.to_sql(
        "fmcg_sales",
        engine,
        if_exists="append",
        index=False
    )

    print(f"Loaded {file}")

print("\n✅ All parquet files loaded successfully!")
