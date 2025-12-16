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