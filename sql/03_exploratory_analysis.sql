/* =====================================================================
   03_exploratory_analysis.sql
   Purpose : Understand the shape of the cleaned data (sales_clean).
   ===================================================================== */

-- 3.1 Headline KPIs
SELECT
    COUNT(*)                                   AS total_transactions,
    MIN(invoice_date)                          AS first_date,
    MAX(invoice_date)                          AS last_date,
    SUM(units_sold)                            AS total_units,
    ROUND(SUM(total_sales), 0)                 AS total_sales,
    ROUND(SUM(operating_profit), 0)            AS total_profit,
    ROUND(100.0 * SUM(operating_profit) / SUM(total_sales), 2) AS overall_margin_pct,
    ROUND(AVG(total_sales), 0)                 AS avg_sale_per_transaction
FROM sales_clean;

-- 3.2 Dimension cardinality
SELECT
    COUNT(DISTINCT retailer)     AS retailers,
    COUNT(DISTINCT region)       AS regions,
    COUNT(DISTINCT state)        AS states,
    COUNT(DISTINCT city)         AS cities,
    COUNT(DISTINCT product)      AS products,
    COUNT(DISTINCT sales_method) AS sales_methods
FROM sales_clean;

-- 3.3 Distribution of key numeric columns
SELECT
    MIN(price_per_unit) AS min_price, ROUND(AVG(price_per_unit), 2) AS avg_price, MAX(price_per_unit) AS max_price,
    MIN(units_sold)     AS min_units, ROUND(AVG(units_sold), 0)     AS avg_units, MAX(units_sold)     AS max_units,
    MIN(operating_margin) AS min_margin, ROUND(AVG(operating_margin), 3) AS avg_margin, MAX(operating_margin) AS max_margin
FROM sales_clean;

-- 3.4 Transactions per sales method and year
SELECT sales_year, sales_method, COUNT(*) AS transactions
FROM sales_clean
GROUP BY sales_year, sales_method
ORDER BY sales_year, sales_method;

-- 3.5 How many rows carry the sales-vs-price*units gap flag?
SELECT sales_gap_flag, COUNT(*) AS rows_count, ROUND(SUM(total_sales), 0) AS reported_sales
FROM sales_clean
GROUP BY sales_gap_flag;

-- 3.6 Sales coverage: which retailers sell through which methods?
SELECT retailer, sales_method, COUNT(*) AS transactions
FROM sales_clean
GROUP BY retailer, sales_method
ORDER BY retailer, transactions DESC;
