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