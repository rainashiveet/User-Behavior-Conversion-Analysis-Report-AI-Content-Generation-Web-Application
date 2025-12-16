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