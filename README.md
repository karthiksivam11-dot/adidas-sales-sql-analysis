# Adidas US Sales Analysis (2020-2021) — SQL Project

An end-to-end data analysis project written **entirely in SQL**: data loading, data-quality audit, cleaning, exploratory analysis, business questions, and advanced analytics (CTEs, window functions, views).

| | |
|---|---|
| **Dataset** | Adidas US retail sales, 9,648 transactions, Jan 2020 - Dec 2021 |
| **Tool / dialect** | SQLite 3.25+ (works in `sqlite3` CLI or DB Browser for SQLite) |
| **Skills shown** | Data cleaning, aggregation, CASE logic, subqueries, CTEs, `RANK`, `ROW_NUMBER`, `LAG`, `NTILE`, running totals, moving averages, views |

## Project structure

```
adidas-sales-sql-analysis/
├── data/adidas_sales_2020_2021.csv     # source data (exported from the Excel file)
├── sql/
│   ├── 01_create_and_load.sql          # create raw table + import CSV
│   ├── 02_data_cleaning.sql            # quality audit -> sales_clean table
│   ├── 03_exploratory_analysis.sql     # KPIs, distributions, coverage
│   ├── 04_business_analysis.sql        # 14 business questions
│   └── 05_advanced_analysis.sql        # window functions, tiers, views
└── results/query_results.txt           # output of every query
```

## How to run

```bash
sqlite3 adidas.db
.read sql/01_create_and_load.sql
.read sql/02_data_cleaning.sql
.read sql/03_exploratory_analysis.sql
.read sql/04_business_analysis.sql
.read sql/05_advanced_analysis.sql
```

Using **DB Browser for SQLite** instead? Run the `CREATE TABLE` in file 01, import the CSV through *File > Import > Table from CSV file*, then run files 02-05 in order.

> Using MySQL or PostgreSQL? Only the date functions need changing (`STRFTIME`, `DATE`, `||`). Everything else is standard SQL.

## Data quality findings (file 02)

| # | Issue | Action |
|---|---|---|
| 1 | Typo `Men's aparel` (1 row) | Corrected to `Men's Apparel` |
| 2 | 4 rows with 0 units and $0 sales (Foot Locker, Omaha, June 2021) | Removed. 9,648 raw rows became 9,644 clean rows |
| 3 | `Retailer ID` is not unique per retailer (Kohl's has 4 IDs) | Used retailer **name** as the key |
| 4 | `Total Sales` does not equal `Price x Units` on 5,758 Online/Outlet rows (reported = exactly 10% of calculated: $3.35M vs $33.5M) | Kept the reported value as the source of truth, because operating profit is consistent with it. Rows are flagged with `sales_gap_flag` |
| 5 | 2020 has about 100 rows/month vs about 700/month in 2021, and Amazon has no 2020 data | Year-over-year totals are not comparable. Margins and averages are used instead |

No NULLs and no duplicate rows were found.

## Key insights

**Overall:** $89.99M in sales, $33.21M operating profit, **36.9% margin**, 2.48M units, 9,644 transactions.

1. **Retailers:** West Gear leads with $24.3M (27% of sales). The top 3 retailers (West Gear, Foot Locker, Sports Direct) make up **71.7%** of sales. Sports Direct has the best margin (40.7%) and Walmart the lowest (34.6%).
2. **Regions:** The West is the largest region (30% of sales) but has a below-average margin (33.2%). The South is smaller (16%) but the most profitable (**42.3%**).
3. **States:** New York ($6.4M), California ($6.0M), Florida ($5.9M) and Texas ($4.6M) lead. Washington (26.6%) and Hawaii (26.3%) have the weakest margins despite large sales.
4. **Products:** Men's Street Footwear is the top seller ($20.9M, 39.7% margin). Men's Athletic Footwear has the lowest margin (33.7%).
5. **Sales channel:** In-store brings the most revenue ($35.7M, about $20.5K per transaction). Online has the most transactions (4,887) and the **highest margin (39.0%)**.
6. **Channel mix by retailer:** West Gear is in-store heavy ($15.7M in-store vs about $4M each for outlet and online), while Walmart is outlet heavy.
7. **Seasonality (2021):** Peaks in July ($7.8M) and December ($7.8M), with a low in March ($3.9M).
8. **Margin trend:** Women's Apparel margin rose from 32.1% in 2020 to 39.9% in 2021 (+7.8 pp), the biggest improvement.
9. **Pricing review:** Large-volume West Gear outlet sales in California (Men's Athletic Footwear, Women's Apparel) run at only 10-20% margin.

## Recommendations

- Protect the West Gear and Foot Locker relationships, since two retailers drive about 51% of sales.
- Investigate the low margins in the West (California, Washington, Hawaii), possibly through discounting or pricing.
- Grow Online, which has the best margin, particularly in Women's Apparel (41.9%).
- Have the data owner confirm how `Total Sales` is calculated for Online/Outlet rows (finding #4) before reporting final revenue.

## Limitations

- 2020 is a partial-coverage year, so growth from 2020 to 2021 is largely a data-coverage effect and not a real trend.
- Finding #4 may understate Online/Outlet revenue if price x units is the true value.
