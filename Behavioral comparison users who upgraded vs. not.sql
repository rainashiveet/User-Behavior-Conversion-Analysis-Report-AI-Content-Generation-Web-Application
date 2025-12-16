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