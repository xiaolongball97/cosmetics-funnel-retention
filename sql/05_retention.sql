-- Step 6 (Q2): Retention - do buyers come back?
-- Generated from the project guide. BigQuery Standard SQL, location EU.

-- ---------------------------------------------------------------
-- 6.1 Customer segments
-- ---------------------------------------------------------------
SELECT
  segment,
  COUNT(*) AS customers,
  ROUND(100 * COUNT(*) / SUM(COUNT(*)) OVER (), 1) AS pct_customers,
  ROUND(SUM(revenue)) AS revenue,
  ROUND(100 * SUM(revenue) / SUM(SUM(revenue)) OVER (), 1) AS pct_revenue,
  ROUND(AVG(revenue), 2) AS revenue_per_customer
FROM gold.customers
GROUP BY segment
ORDER BY segment;

-- ---------------------------------------------------------------
-- 6.2 Cohort retention
-- ---------------------------------------------------------------
CREATE OR REPLACE TABLE gold.cohort_retention AS
WITH customer_months AS (
  SELECT DISTINCT
    c.user_id,
    c.cohort_month,
    DATE_DIFF(DATE_TRUNC(o.order_date, MONTH), c.cohort_month, MONTH) AS month_number
  FROM gold.customers AS c
  JOIN gold.orders AS o ON o.user_id = c.user_id
),
cohort_size AS (
  SELECT cohort_month, COUNT(*) AS customers
  FROM gold.customers
  GROUP BY cohort_month
)
SELECT
  m.cohort_month,
  m.month_number,
  s.customers AS cohort_customers,
  COUNT(*) AS active_customers,
  ROUND(100 * COUNT(*) / s.customers, 1) AS retention_pct
FROM customer_months AS m
JOIN cohort_size AS s ON s.cohort_month = m.cohort_month
GROUP BY m.cohort_month, m.month_number, s.customers;

SELECT * FROM gold.cohort_retention ORDER BY cohort_month, month_number;

-- ---------------------------------------------------------------
-- 6.3 Repeat within 30 and 60 days
-- ---------------------------------------------------------------
SELECT
  cohort_month,
  COUNT(*) AS customers,
  ROUND(100 * AVG(IF(first_order_time < TIMESTAMP '2020-01-31',
      IF(repeat_order_time < TIMESTAMP_ADD(first_order_time, INTERVAL 30 DAY), 1, 0), NULL)), 1) AS repeat_30d_pct,
  ROUND(100 * AVG(IF(first_order_time < TIMESTAMP '2020-01-01',
      IF(repeat_order_time < TIMESTAMP_ADD(first_order_time, INTERVAL 60 DAY), 1, 0), NULL)), 1) AS repeat_60d_pct
FROM gold.customers
GROUP BY cohort_month
ORDER BY cohort_month;

-- ---------------------------------------------------------------
-- 6.4 Time to second order
-- ---------------------------------------------------------------
SELECT
  CASE
    WHEN days < 7 THEN '1: 1-6 days'
    WHEN days < 14 THEN '2: 7-13 days'
    WHEN days < 30 THEN '3: 14-29 days'
    WHEN days < 60 THEN '4: 30-59 days'
    ELSE '5: 60+ days'
  END AS time_to_repeat,
  COUNT(*) AS customers,
  ROUND(100 * COUNT(*) / SUM(COUNT(*)) OVER (), 1) AS pct
FROM (
  SELECT TIMESTAMP_DIFF(repeat_order_time, first_order_time, DAY) AS days
  FROM gold.customers
  WHERE repeat_order_time IS NOT NULL
)
GROUP BY time_to_repeat
ORDER BY time_to_repeat;

-- ---------------------------------------------------------------
-- 6.5 Does the first order predict coming back?
-- ---------------------------------------------------------------
SELECT
  CASE
    WHEN first_order_value < 15 THEN '1: under 15'
    WHEN first_order_value < 30 THEN '2: 15-30'
    WHEN first_order_value < 60 THEN '3: 30-60'
    ELSE '4: 60+'
  END AS first_order_band,
  COUNT(*) AS customers,
  ROUND(100 * AVG(IF(repeat_order_time < TIMESTAMP_ADD(first_order_time, INTERVAL 60 DAY), 1, 0)), 1) AS repeat_60d_pct
FROM gold.customers
WHERE first_order_time < TIMESTAMP '2020-01-01'
GROUP BY first_order_band
ORDER BY first_order_band;
