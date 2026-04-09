CREATE TABLE raw_data (
    invoice_no VARCHAR(20),
    stock_code VARCHAR(20),
    description TEXT,
    quantity INT,
    invoice_date TIMESTAMP,
    unit_price DECIMAL(10,2),
    customer_id INT,
    country VARCHAR(50)
);
CREATE TABLE fact_sales AS
SELECT
    invoice_no,
    stock_code,
    description,
    quantity,
    invoice_date,
    unit_price,
    (quantity * unit_price) AS total_price,
    customer_id,
    country
FROM raw_data
WHERE quantity > 0
AND unit_price > 0
AND customer_id IS NOT NULL;
SELECT COUNT(*) FROM fact_sales;
SELECT SUM(total_price) AS total_revenue FROM fact_sales;
SELECT customer_id,
       SUM(total_price) AS spending
FROM fact_sales
GROUP BY customer_id
ORDER BY spending DESC
LIMIT 10;
SELECT description,
       SUM(quantity) AS total_sold
FROM fact_sales
GROUP BY description
ORDER BY total_sold DESC
LIMIT 10;
SELECT COUNT(*) FROM fact_sales;
WITH rfm AS (
    SELECT
        customer_id,
        MAX(invoice_date) AS last_purchase,
        COUNT(DISTINCT invoice_no) AS frequency,
        SUM(total_price) AS monetary
    FROM fact_sales
    GROUP BY customer_id
)
SELECT *,
       NTILE(5) OVER (ORDER BY last_purchase DESC) AS recency_score,
       NTILE(5) OVER (ORDER BY frequency DESC) AS freq_score,
       NTILE(5) OVER (ORDER BY monetary DESC) AS monetary_score
FROM rfm;
WITH rfm AS (
    SELECT
        customer_id,
        MAX(invoice_date) AS last_purchase,
        COUNT(DISTINCT invoice_no) AS frequency,
        SUM(total_price) AS monetary
    FROM fact_sales
    GROUP BY customer_id
),
rfm_scores AS (
    SELECT *,
        NTILE(5) OVER (ORDER BY last_purchase DESC) AS r,
        NTILE(5) OVER (ORDER BY frequency DESC) AS f,
        NTILE(5) OVER (ORDER BY monetary DESC) AS m
    FROM rfm
)
SELECT *,
CASE
    WHEN r >= 4 AND f >= 4 AND m >= 4 THEN 'VIP'
    WHEN f >= 4 THEN 'Loyal'
    WHEN r <= 2 THEN 'At Risk'
    ELSE 'Regular'
END AS customer_segment
FROM rfm_scores;
SELECT customer_segment, COUNT(*) AS customers
FROM (
    WITH rfm AS (
        SELECT
            customer_id,
            MAX(invoice_date) AS last_purchase,
            COUNT(DISTINCT invoice_no) AS frequency,
            SUM(total_price) AS monetary
        FROM fact_sales
        GROUP BY customer_id
    ),
    rfm_scores AS (
        SELECT *,
            NTILE(5) OVER (ORDER BY last_purchase DESC) AS r,
            NTILE(5) OVER (ORDER BY frequency DESC) AS f,
            NTILE(5) OVER (ORDER BY monetary DESC) AS m
        FROM rfm
    )
    SELECT *,
    CASE
        WHEN r >= 4 AND f >= 4 AND m >= 4 THEN 'VIP'
        WHEN f >= 4 THEN 'Loyal'
        WHEN r <= 2 THEN 'At Risk'
        ELSE 'Regular'
    END AS customer_segment
    FROM rfm_scores
) t
GROUP BY customer_segment
ORDER BY customers DESC;
WITH cohort AS (
    SELECT
        customer_id,
        MIN(DATE_TRUNC('month', invoice_date)) AS cohort_month
    FROM fact_sales
    GROUP BY customer_id
),
activity AS (
    SELECT
        customer_id,
        DATE_TRUNC('month', invoice_date) AS activity_month
    FROM fact_sales
)
SELECT
    cohort_month,
    activity_month,
    COUNT(DISTINCT a.customer_id) AS active_customers
FROM cohort c
JOIN activity a
ON c.customer_id = a.customer_id
GROUP BY cohort_month, activity_month
ORDER BY cohort_month, activity_month;
SELECT
    customer_id,
    MAX(invoice_date) AS last_purchase,
    EXTRACT(DAY FROM CURRENT_DATE - MAX(invoice_date)) AS days_inactive
FROM fact_sales
GROUP BY customer_id
HAVING EXTRACT(DAY FROM CURRENT_DATE - MAX(invoice_date)) > 90;
WITH cohort AS (
    SELECT
        customer_id,
        MIN(DATE_TRUNC('month', invoice_date)) AS cohort_month
    FROM fact_sales
    GROUP BY customer_id
),
activity AS (
    SELECT
        customer_id,
        DATE_TRUNC('month', invoice_date) AS activity_month
    FROM fact_sales
)
SELECT
    cohort_month,
    activity_month,
    COUNT(DISTINCT a.customer_id) AS active_customers
FROM cohort c
JOIN activity a
ON c.customer_id = a.customer_id
GROUP BY cohort_month, activity_month
ORDER BY cohort_month, activity_month;
SELECT
    DATE(invoice_date) AS date,
    SUM(total_price) AS daily_revenue,
    SUM(SUM(total_price)) OVER (ORDER BY DATE(invoice_date)) AS cumulative_revenue
FROM fact_sales
GROUP BY date
ORDER BY date;
SELECT
    a.stock_code AS product_A,
    b.stock_code AS product_B,
    COUNT(*) AS frequency
FROM fact_sales a
JOIN fact_sales b
ON a.invoice_no = b.invoice_no
AND a.stock_code <> b.stock_code
GROUP BY product_A, product_B
ORDER BY frequency DESC
LIMIT 20;