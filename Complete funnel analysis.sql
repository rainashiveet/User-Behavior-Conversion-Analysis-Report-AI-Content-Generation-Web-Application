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

