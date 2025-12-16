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