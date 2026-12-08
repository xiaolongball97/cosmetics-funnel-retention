-- Step 4: Core gold tables
-- ---------------------------------------------------------------
-- 4.1 Sessions
-- ---------------------------------------------------------------
CREATE OR REPLACE TABLE gold.sessions AS
SELECT
  user_session,
  MIN(user_id) AS user_id,
  MIN(event_time) AS session_start,
  COUNT(*) AS events,
  IF(COUNTIF(event_type = 'view') > 0, 1, 0) AS viewed,
  IF(COUNTIF(event_type = 'cart') > 0, 1, 0) AS carted,
  IF(COUNTIF(event_type = 'remove_from_cart') > 0, 1, 0) AS removed,
  IF(COUNTIF(event_type = 'purchase') > 0, 1, 0) AS purchased,
  MIN(user_id) IN (SELECT user_id FROM silver.heavy_users) AS is_heavy_user
FROM silver.events
WHERE user_session IS NOT NULL
GROUP BY user_session;

select * from gold.sessions
limit 100

-- ---------------------------------------------------------------
-- 4.2 Orders
-- ---------------------------------------------------------------
CREATE OR REPLACE TABLE gold.orders AS
SELECT
  user_id,
  user_session,
  event_time AS order_time,
  DATE(event_time) AS order_date,
  COUNT(*) AS items,
  ROUND(SUM(price), 2) AS order_value,
  user_id IN (SELECT user_id FROM silver.heavy_users) AS is_heavy_user
FROM silver.events
WHERE event_type = 'purchase'
GROUP BY user_id, user_session, event_time;

select * from gold.orders
limit 100

-- ---------------------------------------------------------------
-- 4.3 Customers
-- ---------------------------------------------------------------
CREATE OR REPLACE TABLE gold.customers AS
WITH orders_with_first AS (
  SELECT
    *,
    MIN(order_time) OVER (PARTITION BY user_id) AS first_order_time
  FROM gold.orders
  WHERE NOT is_heavy_user
)
SELECT
  user_id,
  first_order_time,
  DATE_TRUNC(DATE(first_order_time), MONTH) AS cohort_month,
  MAX(order_time) AS last_order_time,
  COUNT(*) AS orders,
  ROUND(SUM(order_value), 2) AS revenue,
  SUM(IF(order_time = first_order_time, order_value, 0)) AS first_order_value,
  MIN(IF(order_time >= TIMESTAMP_ADD(first_order_time, INTERVAL 1 DAY), order_time, NULL)) AS repeat_order_time,
  CASE
    WHEN COUNT(*) = 1 THEN '1 one-off'
    WHEN COUNT(*) <= 3 THEN '2 repeat (2-3 orders)'
    ELSE '3 loyal (4+ orders)'
  END AS segment
FROM orders_with_first
GROUP BY user_id, first_order_time;


SELECT
  COUNT(*) AS customers,
  COUNTIF(orders > 1) AS more_than_one_order,
  COUNTIF(repeat_order_time IS NOT NULL) AS came_back_later_day,
  ROUND(100 * COUNTIF(repeat_order_time IS NOT NULL) / COUNT(*), 1) AS pct_came_back
FROM gold.customers;