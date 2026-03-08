# 📊 Business Performance & SKU Intelligence Dashboard

## Overview
This project presents an end-to-end **Business Intelligence solution** built using **SQL and Power BI** to analyze company sales performance and perform deep **SKU-level diagnostics**.

The goal of the dashboard is to help businesses understand:

- Overall company performance  
- SKU level demand behavior  
- Inventory inefficiencies  
- Forecast reliability  
- Impact of external factors on sales  

The solution combines **data engineering (SQL)** with **business analytics and visualization (Power BI)** to transform raw operational data into actionable insights.

---

# 📷 Dashboard Preview

## Company Performance Overview
![Company Performance Dashboard](DASHBOARD/1ST-PAGE.jpg)

This page provides a portfolio level overview of business performance including revenue contribution, regional distribution, promotion impact, and category mix.

---

## SKU Performance & Demand Behavior
![SKU Performance Dashboard](DASHBOARD/2ND-PAGE.jpg)

This page analyzes weekly demand patterns, stock levels, seasonality, and SKU lifecycle behavior.

---

## Demand Drivers, Inventory Risk & Forecast Performance
![Forecast and Inventory Dashboard](DASHBOARD/3RD-PAGE.jpg)

This page evaluates forecasting reliability, inventory risks, and external factors influencing demand.

---

# Dataset Description

The dataset represents a **simulated FMCG sales environment** with transactional and weekly operational data.

### Core Entities

### Fact_Sales
- SKU  
- Region  
- Units Sold  
- Price per Unit  
- Promotion Flag  
- Stock Available  
- Transaction Date  

Used for **portfolio-level business performance analysis**.

### Fact_Weekly_Enriched
- SKU  
- Week Number  
- Units Sold  
- Price per Unit  
- Stock Available  
- Expected Demand  
- Delivery Days  
- Momentum  

Used for **weekly operational analysis of a specific SKU**.

---

# SQL Data Engineering

SQL was used to prepare analytical datasets before importing them into Power BI.

Key operations performed:

- Weekly aggregation of sales
- Demand smoothing using rolling averages
- Inventory classification
- Forecast error calculation
- External driver correlation analysis

---

# SQL Views Created

## External Driver Correlation

```sql
CREATE OR REPLACE VIEW view_external_driver_correlation AS
SELECT
    sku,
    region,
    ROUND(CORR(units_sold, avg_temp)::numeric,2) AS temp_correlation,
    ROUND(CORR(units_sold, inflation_index)::numeric,2) AS inflation_correlation,
    ROUND(CORR(units_sold, event_score)::numeric,2) AS event_correlation
FROM weekly_sales_enriched
GROUP BY sku, region;
```

## Lost Revenue Analysis

```sql
CREATE OR REPLACE VIEW view_lost_revenue_analysis AS
SELECT
    w.sku,
    w.region,
    w.week,
    w.stock_available,
    w.units_sold,
    w.rolling_mean_4 AS expected_demand,
    ROUND(
        CASE
            WHEN w.stock_available < w.rolling_mean_4
            THEN GREATEST(w.rolling_mean_4 - w.units_sold,0) * w.price_unit
            ELSE 0
        END,
        2
    ) AS estimated_lost_revenue,
    CASE
        WHEN w.stock_available < w.rolling_mean_4 THEN 'Under-Stocked'
        WHEN w.stock_available > w.rolling_mean_4 * 3 THEN 'Over-Stocked'
        ELSE 'Optimized'
    END AS inventory_status
FROM weekly_sales_enriched w;
```

## Forecast Accuracy View

```sql
CREATE OR REPLACE VIEW view_forecast_accuracy_check AS
SELECT
    sku,
    week,
    units_sold AS actual_units,
    LAG(target_next_week) OVER (
        PARTITION BY sku
        ORDER BY week
    ) AS predicted_units,
    ABS(
        units_sold -
        LAG(target_next_week) OVER (
            PARTITION BY sku
            ORDER BY week
        )
    ) AS absolute_error
FROM weekly_sales_enriched;
```

---

# Key DAX Measures

### Revenue Calculation

```DAX
Total Revenue =
SUMX(
    Fact_Sales,
    Fact_Sales[units_sold] * Fact_Sales[price_unit]
)
```

### Average Price

```DAX
Avg Price per Unit =
DIVIDE(
    [Total Revenue],
    [Total Units Sold]
)
```

### Revenue MoM

```DAX
Revenue MoM % =
VAR CurrentMonthRevenue =
CALCULATE(
    [Total Revenue],
    DATESMTD(Dim_Date[Date])
)

VAR PreviousMonthRevenue =
CALCULATE(
    [Total Revenue],
    DATESMTD(
        DATEADD(Dim_Date[Date],-1,MONTH)
    )
)

RETURN
DIVIDE(
    CurrentMonthRevenue - PreviousMonthRevenue,
    PreviousMonthRevenue
)
```

### Forecast Accuracy

```DAX
Forecast Accuracy % =
1 -
DIVIDE(
    AVERAGE(Forecast_Accuracy[absolute_error]),
    AVERAGE(Forecast_Accuracy[actual_units])
)
```

---

# Key Insights

- Revenue is concentrated among a small number of top SKUs
- Certain regions contribute disproportionately to revenue
- Promotions significantly increase average unit sales
- Inventory shortages lead to measurable lost revenue
- Forecast models show moderate accuracy but can be improved

---

# Challenges Faced

- Managing different data grains between transactional and weekly datasets
- Implementing accurate MoM calculations using weekly data
- Designing dashboards that balance clarity with analytical depth
- Preventing misleading insights when analyzing a single SKU

---
# What I Learned

Through this project I developed practical experience in:

- Building **data pipelines from SQL to Power BI**
- Transforming raw data into **analysis-ready datasets**
- Designing **multi-layer analytical dashboards**
- Writing **advanced SQL queries and analytical views**
- Creating **DAX measures for business calculations**
- Implementing **time intelligence calculations**
- Performing **SKU-level demand diagnostics**
- Analyzing **inventory efficiency and lost revenue**
- Evaluating **forecast accuracy and operational risk**
- Structuring dashboards for **clear business storytelling**
- Communicating insights effectively through **data visualization**

---

# Tools Used

- SQL  
- Power BI  
- DAX  
- GitHub

---

# Project Outcome

This project demonstrates how **data engineering, analytics, and visualization** can be combined to build a **complete business intelligence solution** that supports **data-driven business decision making**.
