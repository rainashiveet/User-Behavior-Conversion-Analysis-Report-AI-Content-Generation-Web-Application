-- Early Indicators of High-Intent Users-- 
WITH 
-- CTE 1: Get all users and their final upgrade status (1 for upgraded, 0 for not)
users_with_upgrade_status AS (
  SELECT 
    u.`user_id`,
    u.`signup_date`,
    CASE WHEN p.`user_id` IS NOT NULL THEN 1 ELSE 0 END AS upgraded
  FROM `users` u
  LEFT JOIN `payments` p ON u.`user_id` = p.`user_id`
),

-- CTE 2: Get all events that occurred within the first 3 days of signup
early_events AS (
  SELECT 
    e.`user_id`,
    e.`event_name`
  FROM `events` e
  JOIN `users` u ON e.`user_id` = u.`user_id`
  WHERE e.`event_time` <= u.`signup_date` + INTERVAL 3 DAY
),

-- CTE 3: Summarize each user's early behavior into flags (1 for performed, 0 for not)
early_behavior_flags AS (
  SELECT 
    `user_id`,
    MAX(CASE WHEN `event_name` = 'used_advanced_feature' THEN 1 ELSE 0 END) AS used_advanced_feature_early,
    MAX(CASE WHEN `event_name` = 'browsed_pricing' THEN 1 ELSE 0 END) AS browsed_pricing_early,
    COUNT(DISTINCT `event_name`) AS distinct_events_early,
    COUNT(*) AS total_events_early
  FROM early_events
  GROUP BY `user_id`
),

-- CTE 4: Combine user status with their early behavior flags. This is our master table for the final query.
combined_data AS (
  SELECT 
    u.`user_id`,
    u.upgraded,
    COALESCE(e.used_advanced_feature_early, 0) AS used_advanced_feature_early,
    COALESCE(e.browsed_pricing_early, 0) AS browsed_pricing_early,
    COALESCE(e.distinct_events_early, 0) AS distinct_events_early,
    COALESCE(e.total_events_early, 0) AS total_events_early
  FROM users_with_upgrade_status u
  LEFT JOIN early_behavior_flags e ON u.`user_id` = e.`user_id`
)

-- Final SELECT: Calculate each metric from the combined_data CTE and present them as separate rows.
SELECT 
  'All Users (Baseline)' AS behavior,
  COUNT(*) AS total_users_with_behavior,
  SUM(upgraded) AS upgraded_users,
  -- The baseline upgrade rate is simply the average of the 'upgraded' column (which is 0 or 1)
  ROUND(AVG(upgraded) * 100.0, 2) AS upgrade_rate_percent
FROM combined_data

UNION ALL

SELECT 
  'Used Advanced Feature (Early)' AS behavior,
  SUM(used_advanced_feature_early) AS total_users_with_behavior,
  SUM(upgraded * used_advanced_feature_early) AS upgraded_users,
  -- Numerator: Sum of users who upgraded AND used the feature. Denominator: Sum of all users who used the feature.
  -- This structure prevents division by zero errors.
  ROUND(SUM(upgraded * used_advanced_feature_early) * 100.0 / SUM(used_advanced_feature_early), 2) AS upgrade_rate_percent
FROM combined_data

UNION ALL

SELECT 
  'Browsed Pricing (Early)' AS behavior,
  SUM(browsed_pricing_early) AS total_users_with_behavior,
  SUM(upgraded * browsed_pricing_early) AS upgraded_users,
  ROUND(SUM(upgraded * browsed_pricing_early) * 100.0 / SUM(browsed_pricing_early), 2) AS upgrade_rate_percent
FROM combined_data

UNION ALL

SELECT 
  'Used 3+ Features (Early)' AS behavior,
  SUM(CASE WHEN distinct_events_early >= 3 THEN 1 ELSE 0 END) AS total_users_with_behavior,
  SUM(upgraded * (CASE WHEN distinct_events_early >= 3 THEN 1 ELSE 0 END)) AS upgraded_users,
  ROUND(SUM(upgraded * (CASE WHEN distinct_events_early >= 3 THEN 1 ELSE 0 END)) * 100.0 / SUM(CASE WHEN distinct_events_early >= 3 THEN 1 ELSE 0 END), 2) AS upgrade_rate_percent
FROM combined_data;