-- Step 7 (Q3): Churn risk - who is about to stop buying?
-- Generated from the project guide. BigQuery Standard SQL, location EU.

-- ---------------------------------------------------------------
-- 7.1 Features as at 1 Jan 2020
-- ---------------------------------------------------------------
CREATE OR REPLACE TABLE gold.churn_features AS
WITH order_history AS (
  SELECT
    user_id,
    COUNT(*) AS orders,
    MIN(order_time) AS first_order_time,
    MAX(order_time) AS last_order_time,
    ROUND(SUM(order_value), 2) AS revenue
  FROM gold.orders
  WHERE order_time < TIMESTAMP '2020-01-01'
    AND NOT is_heavy_user
  GROUP BY user_id
  HAVING COUNT(*) >= 2
),
december_activity AS (
  SELECT
    user_id,
    COUNT(DISTINCT user_session) AS sessions_dec,
    COUNTIF(event_type = 'cart' AND event_time >= TIMESTAMP '2019-12-18') AS carts_last_14d
  FROM silver.events
  WHERE event_time >= TIMESTAMP '2019-12-01'
    AND event_time < TIMESTAMP '2020-01-01'
  GROUP BY user_id
),
next_orders AS (
  SELECT DISTINCT user_id
  FROM gold.orders
  WHERE order_time >= TIMESTAMP '2020-01-01'
)
SELECT
  h.*,
  TIMESTAMP_DIFF(TIMESTAMP '2020-01-01', h.last_order_time, DAY) AS days_since_last_order,
  GREATEST(TIMESTAMP_DIFF(h.last_order_time, h.first_order_time, DAY) / (h.orders - 1), 7) AS usual_gap_days,
  IFNULL(d.sessions_dec, 0) AS sessions_dec,
  IFNULL(d.carts_last_14d, 0) AS carts_last_14d,
  IF(n.user_id IS NULL, 1, 0) AS churned
FROM order_history AS h
LEFT JOIN december_activity AS d ON d.user_id = h.user_id
LEFT JOIN next_orders AS n ON n.user_id = h.user_id;

-- ---------------------------------------------------------------
-- 7.2 The score
-- ---------------------------------------------------------------
CREATE OR REPLACE TABLE gold.churn_scores AS
WITH flags AS (
  SELECT
    *,
    IF(days_since_last_order > 1.5 * usual_gap_days, 1, 0) AS flag_overdue,
    IF(orders = 2, 1, 0) AS flag_only_two_orders,
    IF(sessions_dec = 0, 1, 0) AS flag_no_visit_dec,
    IF(carts_last_14d = 0, 1, 0) AS flag_no_cart_14d
  FROM gold.churn_features
)
SELECT
  *,
  flag_overdue + flag_only_two_orders + flag_no_visit_dec + flag_no_cart_14d AS risk_score
FROM flags;

-- ---------------------------------------------------------------
-- 7.3 Backtest
-- ---------------------------------------------------------------
SELECT
  risk_score,
  COUNT(*) AS customers,
  SUM(churned) AS churned,
  ROUND(100 * AVG(churned), 1) AS churn_pct
FROM gold.churn_scores
GROUP BY risk_score
ORDER BY risk_score;

-- Each warning sign on its own
SELECT 'Overdue' AS sign,
  ROUND(100 * AVG(IF(flag_overdue = 1, churned, NULL)), 1) AS churn_if_yes,
  ROUND(100 * AVG(IF(flag_overdue = 0, churned, NULL)), 1) AS churn_if_no
FROM gold.churn_scores
UNION ALL
SELECT 'Only two orders',
  ROUND(100 * AVG(IF(flag_only_two_orders = 1, churned, NULL)), 1),
  ROUND(100 * AVG(IF(flag_only_two_orders = 0, churned, NULL)), 1)
FROM gold.churn_scores
UNION ALL
SELECT 'No visit in December',
  ROUND(100 * AVG(IF(flag_no_visit_dec = 1, churned, NULL)), 1),
  ROUND(100 * AVG(IF(flag_no_visit_dec = 0, churned, NULL)), 1)
FROM gold.churn_scores
UNION ALL
SELECT 'No add-to-cart in 14 days',
  ROUND(100 * AVG(IF(flag_no_cart_14d = 1, churned, NULL)), 1),
  ROUND(100 * AVG(IF(flag_no_cart_14d = 0, churned, NULL)), 1)
FROM gold.churn_scores;

-- ---------------------------------------------------------------
-- 7.4 Precision in the top 20%
-- ---------------------------------------------------------------
CREATE OR REPLACE TABLE gold.churn_backtest AS
WITH ranked AS (
  SELECT
    *,
    NTILE(5) OVER (ORDER BY risk_score DESC, days_since_last_order DESC) AS risk_group
  FROM gold.churn_scores
)
SELECT
  risk_group,
  COUNT(*) AS customers,
  ROUND(100 * AVG(churned), 1) AS churn_pct,
  ROUND(100 * SUM(churned) / (SELECT SUM(churned) FROM gold.churn_scores), 1) AS pct_of_all_churners,
  ROUND(SUM(revenue)) AS revenue_before_jan
FROM ranked
GROUP BY risk_group;

SELECT * FROM gold.churn_backtest ORDER BY risk_group;

-- ---------------------------------------------------------------
-- 7.5 Size a retention test
-- ---------------------------------------------------------------
WITH top_group AS (
  SELECT 1 - AVG(churned) AS p1, COUNT(*) AS group_size
  FROM (
    SELECT churned, NTILE(5) OVER (ORDER BY risk_score DESC, days_since_last_order DESC) AS risk_group
    FROM gold.churn_scores
  )
  WHERE risk_group = 1
),
inputs AS (
  SELECT p1, p1 + 0.05 AS p2, (p1 + p1 + 0.05) / 2 AS p_avg, group_size
  FROM top_group
)
SELECT
  ROUND(100 * p1, 1) AS current_repurchase_pct,
  ROUND(100 * p2, 1) AS target_repurchase_pct,
  CEIL(POW(1.96 * SQRT(2 * p_avg * (1 - p_avg)) + 0.84 * SQRT(p1 * (1 - p1) + p2 * (1 - p2)), 2)
       / POW(p2 - p1, 2)) AS customers_per_group,
  group_size AS customers_available
FROM inputs;

-- Test sizing formula (from the guide):
-- n = \frac{\left(1.96\sqrt{2\bar{p}(1-\bar{p})} + 0.84\sqrt{p_1(1-p_1)+p_2(1-p_2)}\right)^2}{(p_2-p_1)^2}
