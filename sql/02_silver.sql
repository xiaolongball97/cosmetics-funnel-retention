-- Step 3: Clean into silver
-- ---------------------------------------------------------------
-- 3.1 The clean event table
-- ---------------------------------------------------------------
CREATE OR REPLACE TABLE silver.events
CLUSTER BY user_id, event_type
AS
SELECT DISTINCT
  PARSE_TIMESTAMP('%Y-%m-%d %H:%M:%S UTC', event_time) AS event_time,
  event_type,
  CAST(product_id AS INT64) AS product_id,
  category_id,
  IFNULL(brand, 'unknown') AS brand,
  CAST(price AS FLOAT64) AS price,
  CAST(user_id AS INT64) AS user_id,
  user_session
FROM bronze.events;

select * from silver.events
limit 100

-- ---------------------------------------------------------------
-- 3.2 Heavy users
-- ---------------------------------------------------------------
CREATE OR REPLACE TABLE silver.heavy_users AS
SELECT
  user_id,
  COUNT(DISTINCT user_session) AS sessions,
  COUNTIF(event_type = 'purchase') AS purchase_rows
FROM silver.events
GROUP BY user_id
HAVING COUNT(DISTINCT user_session) >= 200;

select count (*) from silver.heavy_users -- no purhcase probably bots


-- ---------------------------------------------------------------
-- 3.3 Data-quality log
-- ---------------------------------------------------------------
CREATE OR REPLACE TABLE silver.dq_log AS
SELECT 1 AS check_id, 'Exact duplicate rows' AS check_name,
  (SELECT COUNT(*) FROM bronze.events) - (SELECT COUNT(*) FROM silver.events) AS rows_affected,
  'Removed with SELECT DISTINCT' AS action
UNION ALL
SELECT 2, 'Brand missing',
  (SELECT COUNTIF(brand = 'unknown') FROM silver.events),
  'Set to unknown'
UNION ALL
SELECT 3, 'Category name missing',
  (SELECT COUNTIF(category_code IS NULL) FROM bronze.events),
  'Column dropped (98% empty)'
UNION ALL
SELECT 4, 'Session id missing',
  (SELECT COUNTIF(user_session IS NULL) FROM silver.events),
  'Left out of session tables'
UNION ALL
SELECT 5, 'Negative price rows',
  (SELECT COUNTIF(price < 0) FROM silver.events),
  'Kept in order value, flagged'
UNION ALL
SELECT 6, 'Zero price rows',
  (SELECT COUNTIF(price = 0) FROM silver.events),
  'Kept, flagged'
UNION ALL
SELECT 7, 'Sessions with more than one user',
  (SELECT COUNT(*) FROM (
     SELECT user_session FROM silver.events
     WHERE user_session IS NOT NULL
     GROUP BY user_session
     HAVING COUNT(DISTINCT user_id) > 1)),
  'Session given to the smallest user id'
UNION ALL
SELECT 8, 'Sessions lasting more than 1 day',
  (SELECT COUNT(*) FROM (
     SELECT user_session FROM silver.events
     WHERE user_session IS NOT NULL
     GROUP BY user_session
     HAVING TIMESTAMP_DIFF(MAX(event_time), MIN(event_time), HOUR) >= 24)),
  'Kept; session ids get reused'
UNION ALL
SELECT 9, 'Purchase sessions with no add-to-cart',
  (SELECT COUNT(*) FROM (
     SELECT user_session FROM silver.events
     WHERE user_session IS NOT NULL
     GROUP BY user_session
     HAVING COUNTIF(event_type = 'purchase') > 0
        AND COUNTIF(event_type = 'cart') = 0)),
  'Also measure the funnel per user per month'
UNION ALL
SELECT 10, 'Heavy users (200+ sessions)',
  (SELECT COUNT(*) FROM silver.heavy_users),
  'Left out of funnel, retention and churn';

SELECT * FROM silver.dq_log ORDER BY check_id;
