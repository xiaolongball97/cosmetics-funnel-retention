-- Step 2: Profile the raw data
-- Generated from the project guide. BigQuery Standard SQL, location EU.

-- ---------------------------------------------------------------
-- 2.1 Events by month and type
-- ---------------------------------------------------------------
SELECT
  SUBSTR(event_time, 1, 7) AS month,
  event_type,
  COUNT(*) AS events
FROM bronze.events
GROUP BY month, event_type
ORDER BY month, event_type;

-- ---------------------------------------------------------------
-- 2.2 Missing values
-- ---------------------------------------------------------------
SELECT
  COUNT(*) AS total_rows,
  COUNTIF(brand IS NULL) AS brand_missing,
  COUNTIF(category_code IS NULL) AS category_code_missing,
  COUNTIF(user_session IS NULL) AS session_missing,
  COUNTIF(price IS NULL) AS price_missing,
  COUNTIF(user_id IS NULL) AS user_missing
FROM bronze.events;

-- ---------------------------------------------------------------
-- 2.3 How many of each thing
-- ---------------------------------------------------------------
SELECT
  COUNT(DISTINCT user_id) AS users,
  COUNT(DISTINCT user_session) AS sessions,
  COUNT(DISTINCT product_id) AS products,
  COUNT(DISTINCT brand) AS brands,
  MIN(event_time) AS first_event,
  MAX(event_time) AS last_event
FROM bronze.events;

-- ---------------------------------------------------------------
-- 2.4 Exact duplicate rows
-- ---------------------------------------------------------------
SELECT
  event_type,
  SUM(copies - 1) AS extra_rows
FROM (
  SELECT event_time, event_type, product_id, category_id, category_code,
         brand, price, user_id, user_session, COUNT(*) AS copies
  FROM bronze.events
  GROUP BY event_time, event_type, product_id, category_id, category_code,
           brand, price, user_id, user_session
  HAVING COUNT(*) > 1
)
GROUP BY event_type
ORDER BY extra_rows DESC;

-- ---------------------------------------------------------------
-- 2.5 Prices
-- ---------------------------------------------------------------
SELECT
  event_type,
  MIN(CAST(price AS FLOAT64)) AS min_price,
  MAX(CAST(price AS FLOAT64)) AS max_price,
  COUNTIF(CAST(price AS FLOAT64) < 0) AS negative_prices,
  COUNTIF(CAST(price AS FLOAT64) = 0) AS zero_prices
FROM bronze.events
GROUP BY event_type;

-- ---------------------------------------------------------------
-- 2.6 Sessions per user: who looks like a bot?
-- ---------------------------------------------------------------
SELECT
  CASE
    WHEN sessions < 10 THEN '1: under 10'
    WHEN sessions < 50 THEN '2: 10-49'
    WHEN sessions < 200 THEN '3: 50-199'
    ELSE '4: 200+'
  END AS sessions_band,
  COUNT(*) AS users,
  SUM(sessions) AS total_sessions,
  SUM(purchases) AS purchase_rows
FROM (
  SELECT
    user_id,
    COUNT(DISTINCT user_session) AS sessions,
    COUNTIF(event_type = 'purchase') AS purchases
  FROM bronze.events
  GROUP BY user_id
)
GROUP BY sessions_band
ORDER BY sessions_band;

-- ---------------------------------------------------------------
-- 2.7 Busiest days
-- ---------------------------------------------------------------
SELECT
  SUBSTR(event_time, 1, 10) AS day,
  COUNT(*) AS events,
  COUNTIF(event_type = 'purchase') AS purchase_rows
FROM bronze.events
GROUP BY day
ORDER BY events DESC
LIMIT 10;
