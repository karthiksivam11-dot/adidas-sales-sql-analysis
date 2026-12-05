/* =====================================================================
   01_create_and_load.sql
   Project : Adidas US Sales Analysis (2020-2021)
   Dialect : SQLite 3.25+ (window functions required)
   Purpose : Create the raw landing table and load the CSV.
   ---------------------------------------------------------------------
   HOW TO RUN (pick ONE):
   A) sqlite3 CLI, from the project root folder:
        sqlite3 adidas.db
        .read sql/01_create_and_load.sql
   B) DB Browser for SQLite:
        Run the CREATE TABLE below, then
        File > Import > Table from CSV file > data/adidas_sales_2020_2021.csv
        (tick "Column names in first line", import into raw_sales).
   ===================================================================== */

DROP TABLE IF EXISTS raw_sales;

-- Raw layer: loaded exactly as it came from Excel. No cleaning here.
CREATE TABLE raw_sales (
    retailer          TEXT,
    retailer_id       INTEGER,
    invoice_date      TEXT,      -- stored as ISO text 'YYYY-MM-DD'
    region            TEXT,
    state             TEXT,
    city              TEXT,
    product           TEXT,
    price_per_unit    REAL,
    units_sold        INTEGER,
    total_sales       REAL,
    operating_profit  REAL,
    sales_method      TEXT
);

-- Option A only (sqlite3 CLI dot-commands; skip if you used DB Browser)
.mode csv
.import --skip 1 data/adidas_sales_2020_2021.csv raw_sales

-- Sanity check: should return 9648
SELECT COUNT(*) AS rows_loaded FROM raw_sales;
