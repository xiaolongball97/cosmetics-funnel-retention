-- Step 8: PASS/FAIL tests - all ten must PASS
-- Generated from the project guide. BigQuery Standard SQL, location EU.

-- ---------------------------------------------------------------
-- Step 8: PASS/FAIL tests (1 h) — sql/tests.sql
-- ---------------------------------------------------------------
SELECT '01 silver has no duplicate rows' AS test,
  IF((SELECT COUNT(*) FROM silver.events) =
     (SELECT COUNT(*) FROM (SELECT DISTINCT * FROM silver.events)), 'PASS', 'FAIL') AS result
UNION ALL
SELECT '02 every timestamp parsed and inside the window',
  IF((SELECT COUNTIF(event_time IS NULL
                     OR event_time < TIMESTAMP '2019-10-01'
                     OR event_time >= TIMESTAMP '2020-03-01') FROM silver.events) = 0, 'PASS', 'FAIL')
UNION ALL
SELECT '03 only the 4 known event types',
  IF((SELECT COUNTIF(event_type NOT IN ('view', 'cart', 'remove_from_cart', 'purchase')) FROM silver.events) = 0, 'PASS', 'FAIL')
UNION ALL
SELECT '04 one row per session in gold.sessions',
  IF((SELECT COUNT(*) FROM gold.sessions) =
     (SELECT COUNT(DISTINCT user_session) FROM silver.events), 'PASS', 'FAIL')
UNION ALL
SELECT '05 order items add up to purchase rows',
  IF((SELECT SUM(items) FROM gold.orders) =
     (SELECT COUNTIF(event_type = 'purchase') FROM silver.events), 'PASS', 'FAIL')
UNION ALL
SELECT '06 order value adds up to purchase revenue',
  IF(ABS((SELECT SUM(order_value) FROM gold.orders) -
         (SELECT SUM(IF(event_type = 'purchase', price, 0)) FROM silver.events)) < 1, 'PASS', 'FAIL')
UNION ALL
SELECT '07 one row per customer, all non-heavy buyers',
  IF((SELECT COUNT(*) FROM gold.customers) =
     (SELECT COUNT(DISTINCT user_id) FROM gold.orders WHERE NOT is_heavy_user), 'PASS', 'FAIL')
UNION ALL
SELECT '08 month 0 retention is always 100%',
  IF((SELECT COUNTIF(retention_pct != 100) FROM gold.cohort_retention WHERE month_number = 0) = 0, 'PASS', 'FAIL')
UNION ALL
SELECT '09 churn features use no 2020 orders',
  IF((SELECT COUNTIF(last_order_time >= TIMESTAMP '2020-01-01' OR orders < 2) FROM gold.churn_features) = 0, 'PASS', 'FAIL')
UNION ALL
SELECT '10 risk groups cover every scored customer',
  IF((SELECT SUM(customers) FROM gold.churn_backtest) =
     (SELECT COUNT(*) FROM gold.churn_scores), 'PASS', 'FAIL')
ORDER BY test;
