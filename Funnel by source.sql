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