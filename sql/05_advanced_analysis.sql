/* =====================================================================
   05_advanced_analysis.sql
   Purpose : CTEs, window functions, ranking, running totals, growth,
             segmentation and reusable views.
   ===================================================================== */

-- A1. Best product in every region (RANK inside each region)
WITH region_product AS (
    SELECT region, product, ROUND(SUM(total_sales), 0) AS total_sales
    FROM sales_clean
    GROUP BY region, product
)
SELECT region, product, total_sales, sales_rank
FROM (
    SELECT *, RANK() OVER (PARTITION BY region ORDER BY total_sales DESC) AS sales_rank
    FROM region_product
)
WHERE sales_rank <= 2
ORDER BY region, sales_rank;

-- A2. Top state inside each region
WITH state_sales AS (
    SELECT region, state, ROUND(SUM(total_sales), 0) AS total_sales
    FROM sales_clean
    GROUP BY region, state
)
SELECT region, state, total_sales
FROM (
    SELECT *, ROW_NUMBER() OVER (PARTITION BY region ORDER BY total_sales DESC) AS rn
    FROM state_sales
)
WHERE rn = 1
ORDER BY total_sales DESC;

-- A3. Month-over-month growth (LAG)
WITH monthly AS (
    SELECT year_month, SUM(total_sales) AS total_sales
    FROM sales_clean
    GROUP BY year_month
)
SELECT year_month,
       ROUND(total_sales, 0) AS total_sales,
       ROUND(LAG(total_sales) OVER (ORDER BY year_month), 0) AS prev_month_sales,
       ROUND(100.0 * (total_sales - LAG(total_sales) OVER (ORDER BY year_month))
             / LAG(total_sales) OVER (ORDER BY year_month), 1) AS mom_growth_pct
FROM monthly
ORDER BY year_month;

-- A4. Running (cumulative) sales + 3-month moving average
WITH monthly AS (
    SELECT year_month, SUM(total_sales) AS total_sales
    FROM sales_clean
    GROUP BY year_month
)
SELECT year_month,
       ROUND(total_sales, 0) AS total_sales,
       ROUND(SUM(total_sales) OVER (ORDER BY year_month), 0) AS cumulative_sales,
       ROUND(AVG(total_sales) OVER (ORDER BY year_month ROWS BETWEEN 2 PRECEDING AND CURRENT ROW), 0) AS moving_avg_3m
FROM monthly
ORDER BY year_month;

-- A5. Share of total sales by retailer, with cumulative share (Pareto view)
WITH retailer_sales AS (
    SELECT retailer, SUM(total_sales) AS total_sales
    FROM sales_clean
    GROUP BY retailer
)
SELECT retailer,
       ROUND(total_sales, 0) AS total_sales,
       ROUND(100.0 * total_sales / SUM(total_sales) OVER (), 2) AS pct_of_total,
       ROUND(100.0 * SUM(total_sales) OVER (ORDER BY total_sales DESC) / SUM(total_sales) OVER (), 2) AS cumulative_pct
FROM retailer_sales
ORDER BY total_sales DESC;

-- A6. Retailer ranking by year (does the leaderboard change?)
WITH yearly AS (
    SELECT sales_year, retailer, SUM(total_sales) AS total_sales
    FROM sales_clean
    GROUP BY sales_year, retailer
)
SELECT sales_year, retailer, ROUND(total_sales, 0) AS total_sales,
       RANK() OVER (PARTITION BY sales_year ORDER BY total_sales DESC) AS year_rank
FROM yearly
ORDER BY sales_year, year_rank;

-- A7. Year-over-year product margin change (percentage points).
--     Margin (not totals) is used because 2020 has far fewer rows.
WITH product_year AS (
    SELECT product, sales_year,
           100.0 * SUM(operating_profit) / SUM(total_sales) AS margin_pct
    FROM sales_clean
    GROUP BY product, sales_year
)
SELECT product,
       ROUND(MAX(CASE WHEN sales_year = 2020 THEN margin_pct END), 2) AS margin_2020,
       ROUND(MAX(CASE WHEN sales_year = 2021 THEN margin_pct END), 2) AS margin_2021,
       ROUND(MAX(CASE WHEN sales_year = 2021 THEN margin_pct END) -
             MAX(CASE WHEN sales_year = 2020 THEN margin_pct END), 2) AS change_pp
FROM product_year
GROUP BY product
ORDER BY change_pp DESC;

-- A8. City tiers using NTILE (quartiles by total sales)
WITH city_sales AS (
    SELECT city, state, SUM(total_sales) AS total_sales
    FROM sales_clean
    GROUP BY city, state
),
tiered AS (
    SELECT *, NTILE(4) OVER (ORDER BY total_sales DESC) AS tier
    FROM city_sales
)
SELECT CASE tier WHEN 1 THEN 'Tier 1 (top 25%)'
                 WHEN 2 THEN 'Tier 2'
                 WHEN 3 THEN 'Tier 3'
                 ELSE 'Tier 4 (bottom 25%)' END AS city_tier,
       COUNT(*)                        AS cities,
       ROUND(SUM(total_sales), 0)      AS tier_sales,
       ROUND(AVG(total_sales), 0)      AS avg_sales_per_city
FROM tiered
GROUP BY tier
ORDER BY tier;

-- A9. Above-average states: states whose sales exceed the average state
WITH state_sales AS (
    SELECT state, SUM(total_sales) AS total_sales
    FROM sales_clean
    GROUP BY state
)
SELECT state, ROUND(total_sales, 0) AS total_sales,
       ROUND(total_sales - AVG(total_sales) OVER (), 0) AS vs_state_average
FROM state_sales
WHERE total_sales > (SELECT AVG(total_sales) FROM state_sales)
ORDER BY total_sales DESC;

-- A10. Low-margin, high-volume transactions: candidates for pricing review
SELECT retailer, state, product, sales_method,
       units_sold, total_sales, operating_margin
FROM sales_clean
WHERE units_sold >= (SELECT AVG(units_sold) FROM sales_clean)
  AND operating_margin <= 0.20
ORDER BY units_sold DESC
LIMIT 15;

-- A11. Reusable reporting views (connect these to Power BI / Tableau / Excel)
DROP VIEW IF EXISTS vw_monthly_kpis;
CREATE VIEW vw_monthly_kpis AS
SELECT year_month, sales_year, sales_month,
       COUNT(*)                       AS transactions,
       SUM(units_sold)                AS units,
       ROUND(SUM(total_sales), 2)     AS total_sales,
       ROUND(SUM(operating_profit), 2) AS total_profit,
       ROUND(100.0 * SUM(operating_profit) / SUM(total_sales), 2) AS margin_pct
FROM sales_clean
GROUP BY year_month, sales_year, sales_month;

DROP VIEW IF EXISTS vw_region_product_summary;
CREATE VIEW vw_region_product_summary AS
SELECT region, state, retailer, product, gender, category, sales_method, sales_year,
       SUM(units_sold)                AS units,
       ROUND(SUM(total_sales), 2)     AS total_sales,
       ROUND(SUM(operating_profit), 2) AS total_profit
FROM sales_clean
GROUP BY region, state, retailer, product, gender, category, sales_method, sales_year;

SELECT * FROM vw_monthly_kpis ORDER BY year_month LIMIT 5;
