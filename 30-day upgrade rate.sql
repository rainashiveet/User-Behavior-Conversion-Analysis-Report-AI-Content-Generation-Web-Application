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