-- Creating importing and checking for the tables
CREATE DATABASE IF NOT EXISTS user_behavior;
USE user_behavior;
CREATE TABLE IF NOT EXISTS users (
  user_id INT PRIMARY KEY,
  signup_date DATE,
  country VARCHAR(50),
  device VARCHAR(20),
  source VARCHAR(20)
);

CREATE TABLE IF NOT EXISTS events (
  user_id INT,
  event_name VARCHAR(50),
  event_time DATETIME
);

CREATE TABLE IF NOT EXISTS payments (
  user_id INT,
  plan_type VARCHAR(20),
  amount INT,
  payment_date DATE
);

SELECT * FROM users LIMIT 5;
SELECT * FROM events LIMIT 5;
SELECT * FROM payments LIMIT 5;







-- Complete funnel analysis
WITH 
-- Step 1: All users
all_users AS (
  SELECT `user_id`, `signup_date`, `country`, `device`, `source`
  FROM `users`
),

-- Step 2: Users who viewed a feature
viewed_feature AS (
  SELECT DISTINCT `user_id`
  FROM `events`
  WHERE `event_name` = 'viewed_feature'
),

-- Step 3: Users who returned within 7 days
returned_7_days AS (
  SELECT DISTINCT e.`user_id`
  FROM `events` e
  JOIN `users` u ON e.`user_id` = u.`user_id`
  WHERE e.`event_time` <= u.`signup_date` + INTERVAL 7 DAY
    AND e.`event_time` > u.`signup_date`
),

-- Step 4: Users who upgraded
upgraded AS (
  SELECT DISTINCT `user_id`
  FROM `payments`
)

SELECT 
  COUNT(DISTINCT a.`user_id`) AS signed_up,
  COUNT(DISTINCT v.`user_id`) AS viewed_feature,
  COUNT(DISTINCT r.`user_id`) AS returned_7_days,
  COUNT(DISTINCT u.`user_id`) AS upgraded,
  
  -- Conversion rates
  ROUND(COUNT(DISTINCT v.`user_id`) * 100.0 / COUNT(DISTINCT a.`user_id`), 2) AS signup_to_view_rate,
  ROUND(COUNT(DISTINCT r.`user_id`) * 100.0 / COUNT(DISTINCT v.`user_id`), 2) AS view_to_return_rate,
  ROUND(COUNT(DISTINCT u.`user_id`) * 100.0 / COUNT(DISTINCT r.`user_id`), 2) AS return_to_upgrade_rate,
  ROUND(COUNT(DISTINCT u.`user_id`) * 100.0 / COUNT(DISTINCT a.`user_id`), 2) AS signup_to_upgrade_rate
  
FROM all_users a
LEFT JOIN viewed_feature v ON a.`user_id` = v.`user_id`
LEFT JOIN returned_7_days r ON a.`user_id` = r.`user_id`
LEFT JOIN upgraded u ON a.`user_id` = u.`user_id`;





-- Weekly retention analysis
WITH 
-- User signup cohort by week
signup_cohorts AS (
  SELECT 
    `user_id`,
    `signup_date`,
    DATE_SUB(`signup_date`, INTERVAL WEEKDAY(`signup_date`) DAY) AS signup_week
  FROM `users`
),

-- User activity by week
user_activity AS (
  SELECT 
    e.`user_id`,
    DATE_SUB(e.`event_time`, INTERVAL WEEKDAY(e.`event_time`) DAY) AS activity_week,
    c.signup_week,
    WEEK(e.`event_time`, 1) - WEEK(c.`signup_date`, 1) + 1 AS week_number
  FROM `events` e
  JOIN signup_cohorts c ON e.`user_id` = c.`user_id`
  WHERE e.`event_time` >= c.`signup_date`
),

-- Count of users by cohort and activity week
cohort_activity AS (
  SELECT 
    signup_week,
    week_number,
    COUNT(DISTINCT `user_id`) AS active_users
  FROM user_activity
  WHERE week_number <= 8  -- Analyze first 8 weeks
  GROUP BY signup_week, week_number
),

-- Count of users in each signup cohort
cohort_sizes AS (
  SELECT 
    signup_week,
    COUNT(DISTINCT `user_id`) AS cohort_size
  FROM signup_cohorts
  GROUP BY signup_week
)

SELECT 
  a.signup_week,
  a.week_number,
  a.active_users,
  c.cohort_size,
  ROUND(a.active_users * 100.0 / c.cohort_size, 2) AS retention_rate
FROM cohort_activity a
JOIN cohort_sizes c ON a.signup_week = c.signup_week
ORDER BY a.signup_week, a.week_number;







-- 30-day upgrade rate
WITH 
-- User signups with dates
users_with_dates AS (
  SELECT `user_id`, `signup_date`
  FROM `users`
),

-- Users who upgraded within 30 days
upgraded_30_days AS (
  SELECT 
    p.`user_id`,
    p.`payment_date`,
    u.`signup_date`,
    DATEDIFF(p.`payment_date`, u.`signup_date`) AS days_to_upgrade
  FROM `payments` p
  JOIN users_with_dates u ON p.`user_id` = u.`user_id`
  WHERE p.`payment_date` <= u.`signup_date` + INTERVAL 30 DAY
)

SELECT 
  COUNT(DISTINCT u.`user_id`) AS total_signups,
  COUNT(DISTINCT d.`user_id`) AS upgraded_within_30_days,
  ROUND(COUNT(DISTINCT d.`user_id`) * 100.0 / COUNT(DISTINCT u.`user_id`), 2) AS upgrade_rate_30_days
FROM users_with_dates u
LEFT JOIN upgraded_30_days d ON u.`user_id` = d.`user_id`;





-- Funnel by country
WITH 
-- All users by country
all_users_by_country AS (
  SELECT `country`, COUNT(DISTINCT `user_id`) AS total_users
  FROM `users`
  GROUP BY `country`
),

-- Users who viewed features by country
viewed_feature_by_country AS (
  SELECT 
    u.`country`,
    COUNT(DISTINCT e.`user_id`) AS viewed_feature_users
  FROM `events` e
  JOIN `users` u ON e.`user_id` = u.`user_id`
  WHERE e.`event_name` = 'viewed_feature'
  GROUP BY u.`country`
),

-- Users who returned within 7 days by country
returned_7_days_by_country AS (
  SELECT 
    u.`country`,
    COUNT(DISTINCT e.`user_id`) AS returned_7_days_users
  FROM `events` e
  JOIN `users` u ON e.`user_id` = u.`user_id`
  WHERE e.`event_time` <= u.`signup_date` + INTERVAL 7 DAY
    AND e.`event_time` > u.`signup_date`
  GROUP BY u.`country`
),

-- Users who upgraded by country
upgraded_by_country AS (
  SELECT 
    u.`country`,
    COUNT(DISTINCT p.`user_id`) AS upgraded_users
  FROM `payments` p
  JOIN `users` u ON p.`user_id` = u.`user_id`
  GROUP BY u.`country`
)

SELECT 
  a.`country`,
  a.total_users,
  v.viewed_feature_users,
  r.returned_7_days_users,
  u.upgraded_users,
  
  -- Conversion rates
  ROUND(v.viewed_feature_users * 100.0 / a.total_users, 2) AS signup_to_view_rate,
  ROUND(r.returned_7_days_users * 100.0 / v.viewed_feature_users, 2) AS view_to_return_rate,
  ROUND(u.upgraded_users * 100.0 / r.returned_7_days_users, 2) AS return_to_upgrade_rate,
  ROUND(u.upgraded_users * 100.0 / a.total_users, 2) AS signup_to_upgrade_rate
  
FROM all_users_by_country a
LEFT JOIN viewed_feature_by_country v ON a.`country` = v.`country`
LEFT JOIN returned_7_days_by_country r ON a.`country` = r.`country`
LEFT JOIN upgraded_by_country u ON a.`country` = u.`country`
ORDER BY a.total_users DESC;






-- Funnel by device
WITH 
-- All users by device
all_users_by_device AS (
  SELECT `device`, COUNT(DISTINCT `user_id`) AS total_users
  FROM `users`
  GROUP BY `device`
),

-- Users who viewed features by device
viewed_feature_by_device AS (
  SELECT 
    u.`device`,
    COUNT(DISTINCT e.`user_id`) AS viewed_feature_users
  FROM `events` e
  JOIN `users` u ON e.`user_id` = u.`user_id`
  WHERE e.`event_name` = 'viewed_feature'
  GROUP BY u.`device`
),

-- Users who returned within 7 days by device
returned_7_days_by_device AS (
  SELECT 
    u.`device`,
    COUNT(DISTINCT e.`user_id`) AS returned_7_days_users
  FROM `events` e
  JOIN `users` u ON e.`user_id` = u.`user_id`
  WHERE e.`event_time` <= u.`signup_date` + INTERVAL 7 DAY
    AND e.`event_time` > u.`signup_date`
  GROUP BY u.`device`
),

-- Users who upgraded by device
upgraded_by_device AS (
  SELECT 
    u.`device`,
    COUNT(DISTINCT p.`user_id`) AS upgraded_users
  FROM `payments` p
  JOIN `users` u ON p.`user_id` = u.`user_id`
  GROUP BY u.`device`
)

SELECT 
  a.`device`,
  a.total_users,
  v.viewed_feature_users,
  r.returned_7_days_users,
  u.upgraded_users,
  
  -- Conversion rates
  ROUND(v.viewed_feature_users * 100.0 / a.total_users, 2) AS signup_to_view_rate,
  ROUND(r.returned_7_days_users * 100.0 / v.viewed_feature_users, 2) AS view_to_return_rate,
  ROUND(u.upgraded_users * 100.0 / r.returned_7_days_users, 2) AS return_to_upgrade_rate,
  ROUND(u.upgraded_users * 100.0 / a.total_users, 2) AS signup_to_upgrade_rate
  
FROM all_users_by_device a
LEFT JOIN viewed_feature_by_device v ON a.`device` = v.`device`
LEFT JOIN returned_7_days_by_device r ON a.`device` = r.`device`
LEFT JOIN upgraded_by_device u ON a.`device` = u.`device`
ORDER BY a.total_users DESC;






-- Funnel by source
WITH 
-- All users by source
all_users_by_source AS (
  SELECT `source`, COUNT(DISTINCT `user_id`) AS total_users
  FROM `users`
  GROUP BY `source`
),

-- Users who viewed features by source
viewed_feature_by_source AS (
  SELECT 
    u.`source`,
    COUNT(DISTINCT e.`user_id`) AS viewed_feature_users
  FROM `events` e
  JOIN `users` u ON e.`user_id` = u.`user_id`
  WHERE e.`event_name` = 'viewed_feature'
  GROUP BY u.`source`
),

-- Users who returned within 7 days by source
returned_7_days_by_source AS (
  SELECT 
    u.`source`,
    COUNT(DISTINCT e.`user_id`) AS returned_7_days_users
  FROM `events` e
  JOIN `users` u ON e.`user_id` = u.`user_id`
  WHERE e.`event_time` <= u.`signup_date` + INTERVAL 7 DAY
    AND e.`event_time` > u.`signup_date`
  GROUP BY u.`source`
),

-- Users who upgraded by source
upgraded_by_source AS (
  SELECT 
    u.`source`,
    COUNT(DISTINCT p.`user_id`) AS upgraded_users
  FROM `payments` p
  JOIN `users` u ON p.`user_id` = u.`user_id`
  GROUP BY u.`source`
)

SELECT 
  a.`source`,
  a.total_users,
  v.viewed_feature_users,
  r.returned_7_days_users,
  u.upgraded_users,
  
  -- Conversion rates
  ROUND(v.viewed_feature_users * 100.0 / a.total_users, 2) AS signup_to_view_rate,
  ROUND(r.returned_7_days_users * 100.0 / v.viewed_feature_users, 2) AS view_to_return_rate,
  ROUND(u.upgraded_users * 100.0 / r.returned_7_days_users, 2) AS return_to_upgrade_rate,
  ROUND(u.upgraded_users * 100.0 / a.total_users, 2) AS signup_to_upgrade_rate
  
FROM all_users_by_source a
LEFT JOIN viewed_feature_by_source v ON a.`source` = v.`source`
LEFT JOIN returned_7_days_by_source r ON a.`source` = r.`source`
LEFT JOIN upgraded_by_source u ON a.`source` = u.`source`
ORDER BY a.total_users DESC;






-- Behavioral comparison between users who upgraded vs. those who didn't
WITH 
-- All users
all_users AS (
  SELECT `user_id`, `signup_date`
  FROM `users`
),

-- Users who upgraded
upgraded_users AS (
  SELECT DISTINCT `user_id`
  FROM `payments`
),

-- User event counts
user_event_counts AS (
  SELECT 
    `user_id`,
    COUNT(*) AS total_events,
    COUNT(DISTINCT `event_name`) AS distinct_event_types,
    MIN(`event_time`) AS first_event_time,
    MAX(`event_time`) AS last_event_time
  FROM `events`
  GROUP BY `user_id`
),

-- First viewed feature time
first_viewed_feature AS (
  SELECT 
    `user_id`,
    MIN(`event_time`) AS first_viewed_feature_time
  FROM `events`
  WHERE `event_name` = 'viewed_feature'
  GROUP BY `user_id`
),

-- Time to upgrade for converters
time_to_upgrade AS (
  SELECT 
    p.`user_id`,
    DATEDIFF(MIN(p.`payment_date`), u.`signup_date`) AS days_to_upgrade
  FROM `payments` p
  JOIN `users` u ON p.`user_id` = u.`user_id`
  GROUP BY p.`user_id`, u.`signup_date`
),

-- Combined data
combined_data AS (
  SELECT 
    a.`user_id`,
    a.`signup_date`,
    CASE WHEN u.`user_id` IS NOT NULL THEN 1 ELSE 0 END AS upgraded,
    COALESCE(e.total_events, 0) AS total_events,
    COALESCE(e.distinct_event_types, 0) AS distinct_event_types,
    CASE 
      WHEN e.first_event_time IS NOT NULL AND e.last_event_time IS NOT NULL 
      THEN DATEDIFF(e.last_event_time, e.first_event_time) 
      ELSE 0 
    END AS active_days,
    CASE 
      WHEN f.first_viewed_feature_time IS NOT NULL 
      THEN DATEDIFF(f.first_viewed_feature_time, a.`signup_date`) 
      ELSE NULL 
    END AS time_to_first_feature,
    t.days_to_upgrade
  FROM all_users a
  LEFT JOIN upgraded_users u ON a.`user_id` = u.`user_id`
  LEFT JOIN user_event_counts e ON a.`user_id` = e.`user_id`
  LEFT JOIN first_viewed_feature f ON a.`user_id` = f.`user_id`
  LEFT JOIN time_to_upgrade t ON a.`user_id` = t.`user_id`
)

SELECT 
  upgraded,
  COUNT(*) AS user_count,
  AVG(total_events) AS avg_total_events,
  AVG(distinct_event_types) AS avg_distinct_event_types,
  AVG(active_days) AS avg_active_days,
  AVG(time_to_first_feature) AS avg_days_to_first_feature,
  AVG(days_to_upgrade) AS avg_days_to_upgrade
FROM combined_data
GROUP BY upgraded;





-- Event correlation with upgrade
WITH 
-- All users with upgrade status
users_with_upgrade_status AS (
  SELECT 
    u.`user_id`,
    CASE WHEN p.`user_id` IS NOT NULL THEN 1 ELSE 0 END AS upgraded
  FROM `users` u
  LEFT JOIN `payments` p ON u.`user_id` = p.`user_id`
),

-- Events by user and event type
user_events AS (
  SELECT 
    `user_id`,
    `event_name`,
    COUNT(*) AS event_count
  FROM `events`
  GROUP BY `user_id`, `event_name`
),

-- Event usage by upgrade status
event_usage_by_status AS (
  SELECT 
    e.`event_name`,
    u.upgraded,
    COUNT(DISTINCT e.`user_id`) AS users_with_event,
    AVG(e.event_count) AS avg_event_count_per_user
  FROM user_events e
  JOIN users_with_upgrade_status u ON e.`user_id` = u.`user_id`
  GROUP BY e.`event_name`, u.upgraded
),

-- Total users by upgrade status
total_users_by_status AS (
  SELECT 
    upgraded,
    COUNT(*) AS total_users
  FROM users_with_upgrade_status
  GROUP BY upgraded
)

SELECT 
  e.`event_name`,
  e.upgraded,
  e.users_with_event,
  t.total_users,
  ROUND(e.users_with_event * 100.0 / t.total_users, 2) AS percentage_of_users,
  e.avg_event_count_per_user
FROM event_usage_by_status e
JOIN total_users_by_status t ON e.upgraded = t.upgraded
ORDER BY e.`event_name`, e.upgraded;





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