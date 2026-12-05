/* =====================================================================
   04_business_analysis.sql
   Purpose : Answer core business questions with aggregate SQL.
   Metric  : Sales = reported total_sales ; Profit = operating_profit
   NOTE    : 2020 is a partial-coverage year (~100 rows/month vs ~700 in
             2021) so compare years using margin / averages, not totals.
   ===================================================================== */

-- Q1. Sales, profit and margin by year
SELECT sales_year,
       COUNT(*)                          AS transactions,
       SUM(units_sold)                   AS units,
       ROUND(SUM(total_sales), 0)        AS total_sales,
       ROUND(SUM(operating_profit), 0)   AS total_profit,
       ROUND(100.0 * SUM(operating_profit) / SUM(total_sales), 2) AS margin_pct,
       ROUND(AVG(total_sales), 0)        AS avg_sale_per_transaction
FROM sales_clean
GROUP BY sales_year
ORDER BY sales_year;

-- Q2. Which retailers drive the most sales and profit?
SELECT retailer,
       ROUND(SUM(total_sales), 0)       AS total_sales,
       ROUND(SUM(operating_profit), 0)  AS total_profit,
       ROUND(100.0 * SUM(operating_profit) / SUM(total_sales), 2) AS margin_pct,
       SUM(units_sold)                  AS units
FROM sales_clean
GROUP BY retailer
ORDER BY total_sales DESC;

-- Q3. Regional performance
SELECT region,
       ROUND(SUM(total_sales), 0)       AS total_sales,
       ROUND(SUM(operating_profit), 0)  AS total_profit,
       ROUND(100.0 * SUM(operating_profit) / SUM(total_sales), 2) AS margin_pct,
       ROUND(100.0 * SUM(total_sales) / (SELECT SUM(total_sales) FROM sales_clean), 2) AS pct_of_total_sales
FROM sales_clean
GROUP BY region
ORDER BY total_sales DESC;

-- Q4. Top 10 states by sales
SELECT state, region,
       ROUND(SUM(total_sales), 0)       AS total_sales,
       ROUND(SUM(operating_profit), 0)  AS total_profit,
       ROUND(100.0 * SUM(operating_profit) / SUM(total_sales), 2) AS margin_pct
FROM sales_clean
GROUP BY state, region
ORDER BY total_sales DESC
LIMIT 10;

-- Q5. Bottom 5 states by sales
SELECT state, region, ROUND(SUM(total_sales), 0) AS total_sales
FROM sales_clean
GROUP BY state, region
ORDER BY total_sales ASC
LIMIT 5;

-- Q6. Top 10 cities by sales
SELECT city, state,
       ROUND(SUM(total_sales), 0)       AS total_sales,
       ROUND(SUM(operating_profit), 0)  AS total_profit
FROM sales_clean
GROUP BY city, state
ORDER BY total_sales DESC
LIMIT 10;

-- Q7. Product performance (sales, profit, margin, avg price)
SELECT product,
       SUM(units_sold)                  AS units,
       ROUND(SUM(total_sales), 0)       AS total_sales,
       ROUND(SUM(operating_profit), 0)  AS total_profit,
       ROUND(100.0 * SUM(operating_profit) / SUM(total_sales), 2) AS margin_pct,
       ROUND(AVG(price_per_unit), 2)    AS avg_price
FROM sales_clean
GROUP BY product
ORDER BY total_sales DESC;

-- Q8. Men vs Women, and category view
SELECT gender, category,
       ROUND(SUM(total_sales), 0)       AS total_sales,
       ROUND(SUM(operating_profit), 0)  AS total_profit,
       ROUND(100.0 * SUM(operating_profit) / SUM(total_sales), 2) AS margin_pct
FROM sales_clean
GROUP BY gender, category
ORDER BY total_sales DESC;

-- Q9. Sales method comparison (In-store vs Outlet vs Online)
SELECT sales_method,
       COUNT(*)                         AS transactions,
       ROUND(SUM(total_sales), 0)       AS total_sales,
       ROUND(SUM(operating_profit), 0)  AS total_profit,
       ROUND(100.0 * SUM(operating_profit) / SUM(total_sales), 2) AS margin_pct,
       ROUND(AVG(total_sales), 0)       AS avg_sale_per_transaction
FROM sales_clean
GROUP BY sales_method
ORDER BY total_sales DESC;

-- Q10. Monthly sales trend
SELECT year_month,
       COUNT(*)                         AS transactions,
       ROUND(SUM(total_sales), 0)       AS total_sales,
       ROUND(SUM(operating_profit), 0)  AS total_profit
FROM sales_clean
GROUP BY year_month
ORDER BY year_month;

-- Q11. Seasonality: which calendar month is strongest? (average per transaction avoids the 2020 coverage gap)
SELECT sales_month,
       ROUND(AVG(total_sales), 0)       AS avg_sale_per_transaction,
       ROUND(100.0 * SUM(operating_profit) / SUM(total_sales), 2) AS margin_pct
FROM sales_clean
GROUP BY sales_month
ORDER BY sales_month;

-- Q12. Quarterly performance
SELECT sales_year, sales_quarter,
       ROUND(SUM(total_sales), 0)       AS total_sales,
       ROUND(SUM(operating_profit), 0)  AS total_profit
FROM sales_clean
GROUP BY sales_year, sales_quarter
ORDER BY sales_year, sales_quarter;

-- Q13. Retailer x sales method matrix (sales)
SELECT retailer,
       ROUND(SUM(CASE WHEN sales_method = 'In-store' THEN total_sales ELSE 0 END), 0) AS in_store,
       ROUND(SUM(CASE WHEN sales_method = 'Outlet'   THEN total_sales ELSE 0 END), 0) AS outlet,
       ROUND(SUM(CASE WHEN sales_method = 'Online'   THEN total_sales ELSE 0 END), 0) AS online
FROM sales_clean
GROUP BY retailer
ORDER BY retailer;

-- Q14. Highest-margin combinations (min 100 transactions so results are reliable)
SELECT product, sales_method,
       COUNT(*)                         AS transactions,
       ROUND(100.0 * SUM(operating_profit) / SUM(total_sales), 2) AS margin_pct
FROM sales_clean
GROUP BY product, sales_method
HAVING COUNT(*) >= 100
ORDER BY margin_pct DESC
LIMIT 10;
