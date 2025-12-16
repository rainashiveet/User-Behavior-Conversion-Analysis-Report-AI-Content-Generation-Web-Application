CREATE DATABASE user_behavior;
USE user_behavior;
CREATE TABLE users (
  user_id INT PRIMARY KEY,
  signup_date DATE,
  country VARCHAR(50),
  device VARCHAR(20),
  source VARCHAR(20)
);
CREATE TABLE events (
  user_id INT,
  event_name VARCHAR(50),
  event_time DATETIME
);
CREATE TABLE payments (
  user_id INT,
  plan_type VARCHAR(20),
  amount INT,
  payment_date DATE
);
SELECT * FROM users LIMIT 5;
SELECT * FROM events LIMIT 5;
SELECT * FROM payments LIMIT 5;
