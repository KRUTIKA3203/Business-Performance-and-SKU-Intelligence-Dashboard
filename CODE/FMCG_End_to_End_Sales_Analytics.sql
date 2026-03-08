/* ============================================================================
   PROJECT: FMCG Daily Sales Analytics (2022–2024)
   AUTHOR: Krutika Kishor Chaudhari
   DATABASE: PostgreSQL

   PURPOSE:
   This SQL script performs end-to-end analysis of FMCG sales data.
   It covers data loading, transformation, descriptive analytics,
   inventory health, promotion effectiveness, lifecycle validation,
   external driver sensitivity, and forecast accuracy checks.

   NOTE:
   Queries are written to reflect real-world analytical workflows
   rather than purely academic SQL usage.
============================================================================ */


/* ============================================================================
   SECTION 0: DATA SETUP & INGESTION
   Objective:
   Create base tables and load raw and enriched datasets into the database.
============================================================================ */

-- Main fact table containing daily transactional FMCG sales data
CREATE TABLE fmcg_sales (
    sale_date DATE,                -- Date of sale
    sku TEXT,                       -- Product SKU
    brand TEXT,                     -- Brand name
    segment TEXT,                   -- Product segment
    category TEXT,                  -- Product category
    channel TEXT,                   -- Sales channel
    region TEXT,                    -- Geographic region
    pack_type TEXT,                 -- Pack type (Single / Multipack / Carton)
    price_unit NUMERIC(10,2),       -- Selling price per unit
    promotion_flag BOOLEAN,         -- Promotion indicator
    delivery_days NUMERIC,          -- Delivery lead time
    stock_available NUMERIC,        -- Stock available on that day
    delivery_qty NUMERIC,           -- Quantity delivered
    units_sold NUMERIC              -- Units sold
);

-- Staging table used only for raw CSV import
CREATE TABLE fmcg_sales_2022_2024 (
    sale_date DATE,
    sku TEXT,
    brand TEXT,
    segment TEXT,
    category TEXT,
    channel TEXT,
    region TEXT,
    pack_type TEXT,
    price_unit NUMERIC(10,2),
    promotion_flag BOOLEAN,
    delivery_days INT,
    stock_available INT,
    delivery_qty INT,
    units_sold INT
);

-- Load raw CSV data into staging table
COPY fmcg_sales_2022_2024
(sale_date, sku, brand, segment, category, channel, region, pack_type,
 price_unit, promotion_flag, delivery_days, stock_available, delivery_qty, units_sold)
FROM 'C:\Users\Parag Patil\Desktop\k\Projects\SALES\FMCG_2022_2024.csv'
DELIMITER ','
CSV HEADER;

-- Merge raw data into main fact table
-- One-time historical load
INSERT INTO fmcg_sales
SELECT *
FROM fmcg_sales_2022_2024;


/* ============================================================================
   SECTION 0.1: WEEKLY DATASETS (MODELING & ENRICHED)
============================================================================ */

-- Weekly dataset prepared for modeling and lag-based features
CREATE TABLE weekly_sales_modeling (
    sku TEXT,
    week DATE,
    channel TEXT,
    region TEXT,
    units_sold INT,
    stock_available NUMERIC(10,2),
    promotion_flag BOOLEAN,
    price_unit NUMERIC(10,2),
    delivery_days NUMERIC(10,2),
    is_holiday_peak BOOLEAN,
    week_number INT,
    S_month INT,
    S_year INT,
    is_holiday_week BOOLEAN,
    is_summer BOOLEAN,
    is_winter BOOLEAN,
    sku_age INT,
    lifecycle_stage TEXT,
    lag_1 NUMERIC(10,2),
    lag_2 NUMERIC(10,2),
    rolling_mean_4 NUMERIC(10,2),
    rolling_std_4 NUMERIC(10,2),
    momentum NUMERIC(10,2),
    target_next_week NUMERIC(10,2)
);

-- Load weekly modeling data
COPY weekly_sales_modeling
FROM 'C:\Users\Parag Patil\Desktop\k\Projects\SALES\weekly_df_final_for_modeling.csv'
DELIMITER ','
CSV HEADER;

-- Enriched weekly dataset with external drivers and engineered features
CREATE TABLE weekly_sales_enriched (
    sku TEXT,
    week DATE,
    channel TEXT,
    region TEXT,
    units_sold INT,
    stock_available NUMERIC(10,2),
    promotion_flag BOOLEAN,
    price_unit NUMERIC(10,2),
    delivery_days NUMERIC(10,2),
    is_holiday_peak BOOLEAN,
    week_number INT,
    S_month INT,
    S_year INT,
    is_holiday_week BOOLEAN,
    is_summer BOOLEAN,
    is_winter BOOLEAN,
    sku_age INT,
    lifecycle_stage TEXT,
    lag_1 NUMERIC(10,2),
    lag_2 NUMERIC(10,2),
    rolling_mean_4 NUMERIC(10,2),
    rolling_std_4 NUMERIC(10,2),
    momentum NUMERIC(10,2),
    target_next_week NUMERIC(10,2),
    price_avg NUMERIC(10,2),
    promo_rate NUMERIC(5,2),
    stock_avg NUMERIC(10,2),
    deliveries INT,
    avg_temp NUMERIC(5,2),
    inflation_index NUMERIC(6,3),
    school_in_session BOOLEAN,
    category_trend NUMERIC(10,2),
    event_score NUMERIC(10,2)
);

-- Load enriched weekly data
COPY weekly_sales_enriched
FROM 'C:\Users\Parag Patil\Desktop\k\Projects\SALES\df_weekly_MI-006_enriched.csv'
DELIMITER ','
CSV HEADER;


/* ============================================================================
   SECTION 1: BUSINESS PERFORMANCE OVERVIEW
============================================================================ */

-- Total demand and revenue across the business
SELECT
    SUM(units_sold) AS total_units_sold,
    SUM(units_sold * price_unit) AS total_revenue
FROM fmcg_sales;


/* ============================================================================
   SECTION 2: TIME-BASED TRENDS & SEASONALITY
============================================================================ */

-- Monthly trend to identify seasonal patterns
SELECT
    EXTRACT(YEAR FROM sale_date) AS year,
    EXTRACT(MONTH FROM sale_date) AS month,
    SUM(units_sold) AS monthly_units,
    SUM(units_sold * price_unit) AS monthly_revenue
FROM fmcg_sales
GROUP BY year, month
ORDER BY year, month;

-- Seasonality index comparing each month to overall average demand
SELECT
    EXTRACT(MONTH FROM sale_date) AS month,
    ROUND(AVG(units_sold), 0) AS avg_units_sold,
    ROUND((SELECT AVG(units_sold) FROM fmcg_sales), 0) AS overall_avg,
    ROUND(
        AVG(units_sold) /
        (SELECT AVG(units_sold) FROM fmcg_sales),
        2
    ) AS seasonality_index
FROM fmcg_sales
GROUP BY month
ORDER BY month;


/* ============================================================================
   SECTION 3: PROMOTION IMPACT ANALYSIS
============================================================================ */

-- Compare sales and revenue between promotion and non-promotion periods
SELECT
    promotion_flag,
    SUM(units_sold) AS units_sold,
    SUM(units_sold * price_unit) AS revenue
FROM fmcg_sales
GROUP BY promotion_flag;


/* ============================================================================
   SECTION 4: CHANNEL & REGION PERFORMANCE
============================================================================ */

-- Channel-wise performance
SELECT
    channel,
    SUM(units_sold) AS units_sold,
    SUM(units_sold * price_unit) AS revenue
FROM fmcg_sales
GROUP BY channel;

-- Region-wise performance
SELECT
    region,
    SUM(units_sold) AS units_sold,
    SUM(units_sold * price_unit) AS revenue
FROM fmcg_sales
GROUP BY region;


/* ============================================================================
   SECTION 5: INVENTORY HEALTH & RISK
============================================================================ */

-- Identify stock-out situations
SELECT
    sale_date,
    sku,
    stock_available,
    units_sold
FROM fmcg_sales
WHERE stock_available = 0;

-- Days of Supply metric to assess inventory sufficiency
SELECT
    sku,
    ROUND(
        AVG(stock_available) / NULLIF(AVG(units_sold), 0),
        2
    ) AS days_of_supply
FROM fmcg_sales
GROUP BY sku;


/* ============================================================================
   SECTION 6: PRICING BEHAVIOR
============================================================================ */

-- Track average daily price changes using window functions
SELECT
    sku,
    sale_date,
    avg_price,
    LAG(avg_price) OVER (PARTITION BY sku ORDER BY sale_date) AS previous_price,
    LEAD(avg_price) OVER (PARTITION BY sku ORDER BY sale_date) AS next_price
FROM (
    SELECT
        sku,
        sale_date,
        ROUND(AVG(price_unit), 2) AS avg_price
    FROM fmcg_sales
    GROUP BY sku, sale_date
) t
ORDER BY sale_date, sku;


/* ============================================================================
   SECTION 7: WEEKLY ANALYSIS USING ENRICHED DATA
============================================================================ */

-- Weekly demand trend
SELECT
    S_year,
    week_number,
    SUM(units_sold) AS weekly_units
FROM weekly_sales_enriched
GROUP BY S_year, week_number
ORDER BY S_year, week_number;

-- Performance by lifecycle stage
SELECT
    lifecycle_stage,
    ROUND(AVG(units_sold), 2) AS avg_units_sold
FROM weekly_sales_enriched
GROUP BY lifecycle_stage;

-- Holiday impact analysis
SELECT
    is_holiday_week,
    ROUND(AVG(units_sold), 2) AS avg_units_sold
FROM weekly_sales_enriched
GROUP BY is_holiday_week;

-- SKU age cohort analysis
SELECT
    sku_age,
    ROUND(AVG(units_sold), 2) AS avg_units_sold
FROM weekly_sales_enriched
GROUP BY sku_age
ORDER BY avg_units_sold DESC;


/* ============================================================================
   SECTION 8: TOP SKUs (PARETO ANALYSIS)
============================================================================ */

-- Identify revenue-driving SKUs
SELECT
    sku,
    SUM(units_sold * price_unit) AS revenue
FROM fmcg_sales
GROUP BY sku
ORDER BY revenue DESC
LIMIT 20;


/* ============================================================================
   SECTION 9: ADVANCED ANALYTICAL VIEWS
============================================================================ */

-- Inventory risk and lost revenue estimation
CREATE OR REPLACE VIEW view_lost_revenue_analysis AS
SELECT
    sku,
    region,
    week,
    stock_available,
    units_sold,
    rolling_mean_4 AS expected_demand,
    ROUND(
        CASE
            WHEN stock_available < rolling_mean_4
            THEN GREATEST(rolling_mean_4 - units_sold, 0) * price_unit
            ELSE 0
        END,
        2
    ) AS estimated_lost_revenue,
    CASE
        WHEN stock_available < rolling_mean_4 THEN 'Under-Stocked'
        WHEN stock_available > rolling_mean_4 * 3 THEN 'Over-Stocked'
        ELSE 'Optimized'
    END AS inventory_status
FROM weekly_sales_enriched;


-- Promotion performance view measuring unit lift

CREATE OR REPLACE VIEW view_promotion_performance AS
SELECT
    sku,
    category,
    ROUND(AVG(CASE WHEN promotion_flag THEN units_sold END), 2) AS avg_promo_units,
    ROUND(AVG(CASE WHEN NOT promotion_flag THEN units_sold END), 2) AS avg_non_promo_units,
    ROUND(
        (
            AVG(CASE WHEN promotion_flag THEN units_sold END)
            -
            AVG(CASE WHEN NOT promotion_flag THEN units_sold END)
        ) /
        NULLIF(AVG(CASE WHEN NOT promotion_flag THEN units_sold END), 0),
        2
    ) AS unit_lift_pct
FROM fmcg_sales
GROUP BY sku, category;


-- External driver sensitivity analysis

CREATE OR REPLACE VIEW view_external_driver_correlation AS
SELECT
    sku,
    region,
    ROUND(CORR(units_sold, avg_temp)::numeric, 2) AS temp_correlation,
    ROUND(CORR(units_sold, inflation_index)::numeric, 2) AS inflation_correlation,
    ROUND(CORR(units_sold, event_score)::numeric, 2) AS event_correlation
FROM weekly_sales_enriched
GROUP BY sku, region;


-- Lifecycle validation using momentum

CREATE OR REPLACE VIEW view_sku_strategic_positioning AS
SELECT
    sku,
    lifecycle_stage,
    ROUND(AVG(momentum), 2) AS avg_momentum,
    ROUND(AVG(units_sold), 2) AS avg_units_sold,
    CASE
        WHEN AVG(momentum) > 1 THEN 'Growing'
        WHEN AVG(momentum) < 1 THEN 'Declining'
        ELSE 'Stable'
    END AS sku_status
FROM weekly_sales_enriched
GROUP BY sku, lifecycle_stage;


-- Forecast accuracy check using lag-based alignment

CREATE OR REPLACE VIEW view_forecast_accuracy_check AS
SELECT
    sku,
    week,
    units_sold AS actual_units,
    LAG(target_next_week) OVER (PARTITION BY sku ORDER BY week) AS predicted_units,
    ABS(
        units_sold -
        LAG(target_next_week) OVER (PARTITION BY sku ORDER BY week)
    ) AS absolute_error
FROM weekly_sales_enriched;

/* ============================================================================
   END OF DOCUMENTATION: SUMMARY, LEARNINGS & CHALLENGES
   ============================================================================

   SUMMARY OF INSIGHTS:
   This analysis transformed raw FMCG sales data into actionable business
   insights across sales performance, seasonality, promotions, inventory
   health, pricing behavior, product lifecycle validation, and forecast
   readiness. The data showed that demand is largely stable and driven more
   by internal factors such as pricing, promotions, and inventory availability
   than by external drivers like temperature or events. Promotions proved to
   be effective for some SKUs but not universally, reinforcing the need for
   SKU-level decision-making rather than blanket strategies. Inventory
   misalignment was identified as a direct source of potential revenue loss,
   highlighting opportunities for improved supply planning.

   KEY LEARNINGS:
   - Seasonality exists but is moderate, supporting controlled inventory planning.
   - Promotion impact varies significantly by SKU and category.
   - Lifecycle labels alone are insufficient without performance validation.
   - Most SKUs exhibit low sensitivity to external factors, indicating stable demand.
   - Forecast predictability differs across products, requiring selective modeling.

   CHALLENGES FACED:
   - Managing multiple data granularities (daily vs weekly) while maintaining
     analytical consistency.
   - Handling PostgreSQL data type constraints (numeric vs double precision)
     during aggregation and rounding.
   - Correctly interpreting high promotion lift and low correlation values
     without misclassifying them as data quality issues.
   - Designing business-safe metrics (e.g., lost revenue) that align with
     real-world operational meaning.

   FINAL REFLECTION:
   This project emphasized that effective analytics goes beyond writing SQL
   queries. It requires aligning technical logic with business context,
   validating assumptions, and communicating insights clearly. The overall
   workflow closely reflects real-world responsibilities of a Senior Data /
   Business Analyst, combining data engineering, analytical reasoning, and
   decision-focused insight generation.

   ============================================================================ */