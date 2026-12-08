-- Step 5 (Q1): Funnel - where do shoppers drop out?
-- Generated from the project guide. BigQuery Standard SQL, location EU.

-- ---------------------------------------------------------------
-- 5.1 Session funnel by month
-- ---------------------------------------------------------------
CREATE OR REPLACE TABLE gold.funnel_monthly AS
SELECT
  DATE_TRUNC(DATE(session_start), MONTH) AS month,
  COUNT(*) AS sessions,
  SUM(viewed) AS view_sessions,
  SUM(carted) AS cart_sessions,
  SUM(purchased) AS purchase_sessions,
  ROUND(100 * AVG(carted), 1) AS cart_rate_pct,
  ROUND(100 * AVG(purchased), 2) AS conversion_pct,
  ROUND(100 * SUM(carted * purchased) / SUM(carted), 1) AS cart_to_purchase_pct
FROM gold.sessions
WHERE NOT is_heavy_user
GROUP BY month;

SELECT * FROM gold.funnel_monthly ORDER BY month;

-- ---------------------------------------------------------------
-- 5.2 User funnel by month
-- ---------------------------------------------------------------
WITH user_month AS (
  SELECT
    DATE_TRUNC(DATE(event_time), MONTH) AS month,
    user_id,
    IF(COUNTIF(event_type = 'view') > 0, 1, 0) AS viewed,
    IF(COUNTIF(event_type = 'cart') > 0, 1, 0) AS carted,
    IF(COUNTIF(event_type = 'purchase') > 0, 1, 0) AS purchased
  FROM silver.events
  WHERE user_id NOT IN (SELECT user_id FROM silver.heavy_users)
  GROUP BY month, user_id
)
SELECT
  month,
  COUNT(*) AS users,
  SUM(carted) AS cart_users,
  SUM(purchased) AS buyers,
  ROUND(100 * AVG(carted), 1) AS cart_rate_pct,
  ROUND(100 * AVG(purchased), 2) AS conversion_pct,
  ROUND(100 * SUM(carted * purchased) / SUM(carted), 1) AS cart_to_purchase_pct,
  SUM(purchased * (1 - carted)) AS buyers_with_no_cart
FROM user_month
GROUP BY month
ORDER BY month;

-- ---------------------------------------------------------------
-- 5.3 Brand conversion
-- ---------------------------------------------------------------
CREATE OR REPLACE TABLE gold.brand_funnel AS
WITH brand_stats AS (
  SELECT
    brand,
    COUNTIF(event_type = 'view') AS views,
    COUNTIF(event_type = 'cart') AS carts,
    COUNTIF(event_type = 'purchase') AS items_sold,
    ROUND(SUM(IF(event_type = 'purchase', price, 0)), 0) AS revenue
  FROM silver.events
  WHERE brand != 'unknown'
    AND user_id NOT IN (SELECT user_id FROM silver.heavy_users)
  GROUP BY brand
  HAVING COUNTIF(event_type = 'view') >= 20000
),
benchmarks AS (
  SELECT
    APPROX_QUANTILES(views, 2)[OFFSET(1)] AS median_views,
    SUM(items_sold) / SUM(views) AS average_rate
  FROM brand_stats
)
SELECT
  brand_stats.*,
  ROUND(100 * items_sold / views, 1) AS sold_per_100_views,
  CASE
    WHEN views >= median_views AND items_sold / views < average_rate THEN '1 Fix: popular, converts below average'
    WHEN views < median_views AND items_sold / views >= average_rate THEN '2 Grow: converts well, needs traffic'
    WHEN views >= median_views THEN '3 Keep: popular and converts well'
    ELSE '4 Watch: small, converts below average'
  END AS action
FROM brand_stats
CROSS JOIN benchmarks;

SELECT * FROM gold.brand_funnel ORDER BY views DESC;

-- ---------------------------------------------------------------
-- 5.4 Daily trend (for the dashboard)
-- ---------------------------------------------------------------
CREATE OR REPLACE TABLE gold.daily_trend AS
SELECT
  DATE(session_start) AS day,
  COUNT(*) AS sessions,
  SUM(purchased) AS purchase_sessions,
  ROUND(100 * AVG(purchased), 2) AS conversion_pct
FROM gold.sessions
WHERE NOT is_heavy_user
GROUP BY day;

SELECT * FROM gold.daily_trend ORDER BY purchase_sessions DESC LIMIT 8;
