CREATE DATABASE survey_analytics;
USE survey_analytics;

CREATE TABLE customer_survey (

    customer_id INT,
    customer_name VARCHAR(100),
    gender VARCHAR(20),
    age FLOAT,
    city VARCHAR(100),

    product_category VARCHAR(100),
    product_name VARCHAR(100),

    order_id INT PRIMARY KEY,

    order_date DATE,

    order_amount DECIMAL(10,2),

    delivery_rating INT,
    product_rating INT,
    support_rating INT,

    nps_score INT,

    overall_satisfaction INT,

    repeat_purchase_intent VARCHAR(10),

    issue_reported VARCHAR(10),

    issue_type VARCHAR(100),

    survey_date DATE

);

SET GLOBAL local_infile = 1;
SHOW GLOBAL VARIABLES LIKE 'local_infile';

SELECT COUNT(*) FROM customer_survey;

# Data Cleaning Queries

# Find missing city
SELECT *
FROM customer_survey
WHERE city IS NULL
OR TRIM(city) = '';

SET SQL_SAFE_UPDATES = 0;

#Replace Blank Citie
UPDATE customer_survey
SET city = 'Unknown'
WHERE city IS NULL
OR TRIM(city) = '';

# Find Missing Ages
SELECT *
FROM customer_survey
WHERE age IS NULL;

# Replace Missing Ages
UPDATE customer_survey
SET age = (
    SELECT avg_age
    FROM (
        SELECT ROUND(AVG(age)) AS avg_age
        FROM customer_survey
        WHERE age IS NOT NULL
    ) AS temp
)
WHERE age IS NULL;

#Find Invalid Ratings
SELECT *
FROM customer_survey
WHERE delivery_rating NOT BETWEEN 1 AND 5
OR product_rating NOT BETWEEN 1 AND 5
OR support_rating NOT BETWEEN 1 AND 5;

#Find Invalid NPS Scores
SELECT *
FROM customer_survey
WHERE nps_score NOT BETWEEN 0 AND 10;

#Duplicate Order Check
SELECT order_id,
       COUNT(*)
FROM customer_survey
GROUP BY order_id
HAVING COUNT(*) > 1;

#Business Analysis

#Total Revenue
SELECT
    ROUND(SUM(order_amount),2) AS total_revenue
FROM customer_survey;

#Average Satisfaction
SELECT ROUND(AVG(overall_satisfaction),2) AS avg_satisfaction
FROM customer_survey;

#Revenue By Product Category
SELECT product_category,ROUND(SUM(order_amount),2) AS total_revenue
FROM customer_survey
GROUP BY product_category
ORDER BY total_revenue DESC;

#Average Satisfaction By City
SELECT city,ROUND(AVG(overall_satisfaction),2) AS avg_satisfaction
FROM customer_survey
GROUP BY city
ORDER BY avg_satisfaction DESC;

#Gender Distribution
SELECT gender,COUNT(*) AS total_customers
FROM customer_survey
GROUP BY gender;

#Top 10 Highest Revenue Orders
SELECT
    order_id,
    customer_name,
    product_name,
    order_amount

FROM customer_survey
ORDER BY order_amount DESC
LIMIT 10;

#NPS Analysis

#NPS Segmentation
SELECT
CASE
    WHEN nps_score >= 9 THEN 'Promoter'
    WHEN nps_score >= 7 THEN 'Passive'
    ELSE 'Detractor'
END AS customer_type,
COUNT(*) AS total_customers
FROM customer_survey
GROUP BY customer_type;

#NPS Percentage
SELECT
ROUND(
(
SUM(CASE WHEN nps_score >= 9 THEN 1 ELSE 0 END)
-
SUM(CASE WHEN nps_score <= 6 THEN 1 ELSE 0 END)
)
* 100.0 / COUNT(*), 2
) AS nps_score
FROM customer_survey;

#Complaint Analysis

#Issue Type Analysis
SELECT issue_type,COUNT(*) AS total_issues
FROM customer_survey
WHERE issue_reported = 'Yes'
GROUP BY issue_type
ORDER BY total_issues DESC;

#Complaint Percentage
SELECT
ROUND(
SUM(CASE WHEN issue_reported = 'Yes' THEN 1 ELSE 0 END)
* 100.0 / COUNT(*),2
) AS complaint_percentage
FROM customer_survey;

#Repeat Purchase Analysis
SELECT repeat_purchase_intent,ROUND(AVG(overall_satisfaction),2) AS avg_satisfaction,COUNT(*) AS total_customers
FROM customer_survey
GROUP BY repeat_purchase_intent;

# Widnow function
SELECT city,customer_name,order_amount,RANK() OVER(PARTITION BY city ORDER BY order_amount DESC) AS city_rank
FROM customer_survey;

#Monthly Revenue Trend
SELECT MONTH(order_date) AS month_number,ROUND(SUM(order_amount),2) AS monthly_revenue
FROM customer_survey
GROUP BY MONTH(order_date)
ORDER BY month_number;

#Monthly Satisfaction Trend
SELECT MONTH(survey_date) AS survey_month,ROUND(AVG(overall_satisfaction),2) AS avg_satisfaction
FROM customer_survey
GROUP BY MONTH(survey_date)
ORDER BY survey_month;

#High Risk Customers
SELECT customer_name,city,overall_satisfaction,repeat_purchase_intent
FROM customer_survey
WHERE overall_satisfaction <= 4
AND repeat_purchase_intent = 'No';

#Best Performing Cities
SELECT city,ROUND(AVG(overall_satisfaction),2) AS avg_satisfaction,ROUND(AVG(nps_score),2) AS avg_nps
FROM customer_survey
GROUP BY city
ORDER BY avg_satisfaction DESC;

#Executive Dashboard View
CREATE VIEW executive_dashboard AS
SELECT city,COUNT(*) AS total_orders,ROUND(SUM(order_amount),2) AS total_revenue,ROUND(AVG(overall_satisfaction),2) AS avg_satisfaction,
ROUND(AVG(nps_score),2) AS avg_nps
FROM customer_survey
GROUP BY city;

SELECT * FROM executive_dashboard;

# Stored Procedure
DELIMITER //
CREATE PROCEDURE GetLowRatedCustomers()
BEGIN
    SELECT
        customer_name,
        city,
        overall_satisfaction,
        issue_type
    FROM customer_survey
    WHERE overall_satisfaction <= 4;
END //
DELIMITER ;

CALL GetLowRatedCustomers();

#Audit Table
CREATE TABLE audit_log (
    log_id INT PRIMARY KEY AUTO_INCREMENT,
    order_id INT,
    action_type VARCHAR(50),
    action_time TIMESTAMP DEFAULT CURRENT_TIMESTAMP
);

# TRIGGER

DELIMITER //
CREATE TRIGGER survey_insert_trigger
AFTER INSERT
ON customer_survey
FOR EACH ROW
BEGIN
    INSERT INTO audit_log(
        order_id,
        action_type
    )
    VALUES(
        NEW.order_id,
        'INSERT'
    );
END //
DELIMITER ;

#Index Optimization

#Create Indexes
CREATE INDEX idx_city
ON customer_survey(city);
CREATE INDEX idx_category
ON customer_survey(product_category);
CREATE INDEX idx_order_date
ON customer_survey(order_date);