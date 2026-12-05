/* =====================================================================
   02_data_cleaning.sql
   Purpose : Audit data quality, then build the cleaned analysis table.
   Findings from the audit (see Section 1):
     1. One typo in product name: "Men's aparel"  -> "Men's Apparel"
     2. 4 rows with 0 units sold / 0 sales (Foot Locker, Omaha, Jun 2021)
     3. Retailer ID is NOT unique per retailer (it behaves like an
        account/market ID), so retailer NAME is used as the retailer key.
     4. Online/Outlet rows: total_sales is often ~10% of
        price_per_unit * units_sold, while operating_profit stays
        consistent with the REPORTED total_sales. We keep the reported
        value as the source of truth, and flag the rows (sales_gap_flag).
     5. 2020 has ~100 rows/month vs ~700/month in 2021 (partial coverage),
        so year-over-year growth must be read with caution.
   ===================================================================== */

/* ---------- SECTION 1: DATA QUALITY AUDIT ---------- */

-- 1.1 Missing values per column
SELECT
    SUM(CASE WHEN retailer         IS NULL OR TRIM(retailer)  = '' THEN 1 ELSE 0 END) AS null_retailer,
    SUM(CASE WHEN invoice_date     IS NULL OR TRIM(invoice_date) = '' THEN 1 ELSE 0 END) AS null_date,
    SUM(CASE WHEN region           IS NULL OR TRIM(region)    = '' THEN 1 ELSE 0 END) AS null_region,
    SUM(CASE WHEN state            IS NULL OR TRIM(state)     = '' THEN 1 ELSE 0 END) AS null_state,
    SUM(CASE WHEN city             IS NULL OR TRIM(city)      = '' THEN 1 ELSE 0 END) AS null_city,
    SUM(CASE WHEN product          IS NULL OR TRIM(product)   = '' THEN 1 ELSE 0 END) AS null_product,
    SUM(CASE WHEN price_per_unit   IS NULL THEN 1 ELSE 0 END) AS null_price,
    SUM(CASE WHEN units_sold       IS NULL THEN 1 ELSE 0 END) AS null_units,
    SUM(CASE WHEN total_sales      IS NULL THEN 1 ELSE 0 END) AS null_sales,
    SUM(CASE WHEN operating_profit IS NULL THEN 1 ELSE 0 END) AS null_profit,
    SUM(CASE WHEN sales_method     IS NULL OR TRIM(sales_method) = '' THEN 1 ELSE 0 END) AS null_method
FROM raw_sales;

-- 1.2 Fully duplicated rows
SELECT COUNT(*) AS duplicate_rows
FROM (
    SELECT retailer, retailer_id, invoice_date, region, state, city, product,
           price_per_unit, units_sold, total_sales, operating_profit, sales_method,
           COUNT(*) AS c
    FROM raw_sales
    GROUP BY 1,2,3,4,5,6,7,8,9,10,11,12
    HAVING COUNT(*) > 1
);

-- 1.3 Inconsistent category spellings (product list reveals the typo)
SELECT product, COUNT(*) AS row_count
FROM raw_sales
GROUP BY product
ORDER BY row_count;

-- 1.4 Rows with zero/negative units or sales
SELECT *
FROM raw_sales
WHERE units_sold <= 0 OR total_sales <= 0;

-- 1.5 Retailer ID is not a unique key for a retailer
SELECT retailer, COUNT(DISTINCT retailer_id) AS distinct_ids
FROM raw_sales
GROUP BY retailer
ORDER BY distinct_ids DESC;

-- 1.6 Does total_sales = price_per_unit * units_sold ?  (by sales method)
SELECT
    sales_method,
    COUNT(*)                                                       AS total_rows,
    SUM(CASE WHEN ABS(total_sales - price_per_unit * units_sold) > 1
             THEN 1 ELSE 0 END)                                    AS mismatched_rows,
    ROUND(100.0 * SUM(CASE WHEN ABS(total_sales - price_per_unit * units_sold) > 1
                           THEN 1 ELSE 0 END) / COUNT(*), 1)       AS pct_mismatched
FROM raw_sales
GROUP BY sales_method
ORDER BY pct_mismatched DESC;

-- 1.6b How big is the gap? Reported sales vs price x units on the mismatched rows
SELECT COUNT(*)                                   AS mismatched_rows,
       ROUND(SUM(total_sales), 0)                 AS reported_sales,
       ROUND(SUM(price_per_unit * units_sold), 0) AS recalculated_sales,
       ROUND(SUM(total_sales) / SUM(price_per_unit * units_sold), 3) AS reported_to_recalculated_ratio
FROM raw_sales
WHERE units_sold > 0 AND ABS(total_sales - price_per_unit * units_sold) > 1;

-- 1.7 Row coverage per month (shows 2020 is sparse)
SELECT SUBSTR(invoice_date, 1, 7) AS year_month, COUNT(*) AS row_count
FROM raw_sales
GROUP BY 1
ORDER BY 1;

/* ---------- SECTION 2: BUILD THE CLEAN TABLE ---------- */

DROP TABLE IF EXISTS sales_clean;

CREATE TABLE sales_clean AS
SELECT
    ROW_NUMBER() OVER (ORDER BY invoice_date, retailer, state, city, product, sales_method) AS sale_id,
    TRIM(retailer)                                           AS retailer,
    retailer_id,
    DATE(invoice_date)                                       AS invoice_date,
    CAST(STRFTIME('%Y', invoice_date) AS INTEGER)            AS sales_year,
    CAST(STRFTIME('%m', invoice_date) AS INTEGER)            AS sales_month,
    STRFTIME('%Y-%m', invoice_date)                          AS year_month,
    'Q' || ((CAST(STRFTIME('%m', invoice_date) AS INTEGER) + 2) / 3) AS sales_quarter,
    TRIM(region)                                             AS region,
    TRIM(state)                                              AS state,
    TRIM(city)                                               AS city,
    -- Fix the product-name typo
    CASE WHEN TRIM(product) = 'Men''s aparel' THEN 'Men''s Apparel'
         ELSE TRIM(product) END                              AS product,
    price_per_unit,
    units_sold,
    total_sales,
    operating_profit,
    ROUND(operating_profit * 1.0 / total_sales, 4)           AS operating_margin,
    TRIM(sales_method)                                       AS sales_method,
    -- Flag rows where reported sales differ from price x units by > $1
    CASE WHEN ABS(total_sales - price_per_unit * units_sold) > 1
         THEN 1 ELSE 0 END                                   AS sales_gap_flag
FROM raw_sales
WHERE units_sold > 0 AND total_sales > 0;      -- drops the 4 zero-sale rows

-- Gender / category helper columns (derived from the cleaned product name)
ALTER TABLE sales_clean ADD COLUMN gender   TEXT;
ALTER TABLE sales_clean ADD COLUMN category TEXT;

UPDATE sales_clean
SET gender   = CASE WHEN product LIKE 'Men%'   THEN 'Men' ELSE 'Women' END,
    category = CASE WHEN product LIKE '%Street Footwear'   THEN 'Street Footwear'
                    WHEN product LIKE '%Athletic Footwear' THEN 'Athletic Footwear'
                    ELSE 'Apparel' END;

-- Indexes to keep the analysis queries fast
CREATE INDEX idx_sc_date     ON sales_clean (invoice_date);
CREATE INDEX idx_sc_region   ON sales_clean (region);
CREATE INDEX idx_sc_retailer ON sales_clean (retailer);

/* ---------- SECTION 3: POST-CLEAN VALIDATION ---------- */

SELECT
    (SELECT COUNT(*) FROM raw_sales)                    AS raw_rows,
    (SELECT COUNT(*) FROM sales_clean)                  AS clean_rows,
    (SELECT COUNT(*) FROM raw_sales) -
    (SELECT COUNT(*) FROM sales_clean)                  AS rows_removed,
    (SELECT COUNT(DISTINCT product) FROM sales_clean)   AS distinct_products;   -- expect 6
