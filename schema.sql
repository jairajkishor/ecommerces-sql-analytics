-- Create raw data table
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

-- Create cleaned fact table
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