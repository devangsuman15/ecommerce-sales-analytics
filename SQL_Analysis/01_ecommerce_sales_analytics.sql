-- E-COMMERCE SALES ANALYTICS | MySQL 8.0
-- Clean reproducibility script. Run only on a fresh test schema.
-- Existing ecommerceanalytics database is not modified.
-- Enable LOCAL INFILE on server and client before running.
-- Run sections individually; stop on errors or unexpected warnings/counts.
-- Do not rerun imports into populated tables.
CREATE DATABASE ecommerceanalytics_rebuild CHARACTER SET utf8mb4;
USE ecommerceanalytics_rebuild;

CREATE TABLE customers (
    customer_id VARCHAR(50) PRIMARY KEY,
    customer_unique_id VARCHAR(50),
    customer_zip_code_prefix INT,
    customer_city VARCHAR(100),
    customer_state VARCHAR(10)
);

CREATE TABLE products (
    product_id VARCHAR(50) PRIMARY KEY,
    product_category_name VARCHAR(100),
    product_name_length FLOAT,
    product_description_length FLOAT,
    product_photos_qty FLOAT,
    product_weight_g FLOAT,
    product_length_cm FLOAT,
    product_height_cm FLOAT,
    product_width_cm FLOAT
);

CREATE TABLE sellers (
    seller_id VARCHAR(50) PRIMARY KEY,
    seller_zip_code_prefix INT,
    seller_city VARCHAR(100),
    seller_state VARCHAR(10)
);

CREATE TABLE orders (
    order_id VARCHAR(50) PRIMARY KEY,
    customer_id VARCHAR(50),
    order_status VARCHAR(30),
    order_purchase_timestamp DATETIME,
    order_approved_at DATETIME,
    order_delivered_carrier_date DATETIME,
    order_delivered_customer_date DATETIME,
    order_estimated_delivery_date DATE,
    FOREIGN KEY (customer_id) REFERENCES customers(customer_id)
);

CREATE TABLE order_items (
    order_id VARCHAR(50),
    order_item_id INT,
    product_id VARCHAR(50),
    seller_id VARCHAR(50),
    shipping_limit_date DATETIME,
    price DECIMAL(10,2),
    freight_value DECIMAL(10,2),
    PRIMARY KEY(order_id,order_item_id),
    FOREIGN KEY(order_id) REFERENCES orders(order_id)
);

CREATE TABLE order_payments (
    order_id VARCHAR(50),
    payment_sequential INT,
    payment_type VARCHAR(30),
    payment_installments INT,
    payment_value DECIMAL(10,2),
    PRIMARY KEY(order_id,payment_sequential),
    FOREIGN KEY(order_id) REFERENCES orders(order_id)
);

CREATE TABLE order_reviews (
    review_record_id INT AUTO_INCREMENT PRIMARY KEY,
    review_id VARCHAR(50) NOT NULL,
    order_id VARCHAR(50) NOT NULL,
    review_score INT,
    review_comment_title VARCHAR(255),
    review_comment_message TEXT,
    review_creation_date DATE,
    review_answer_timestamp DATETIME,
    INDEX idx_review_id(review_id),
    INDEX idx_order_id(order_id)
);

CREATE TABLE product_category_name_translation (
    product_category_name VARCHAR(100) PRIMARY KEY,
    product_category_name_english VARCHAR(100)
);

-- Import customers; expected source rows: 99441
LOAD DATA LOCAL INFILE 'D:/Work/E-Commmerce Project/DATSETINCSV/customers.csv'
INTO TABLE customers
CHARACTER SET utf8mb4
FIELDS TERMINATED BY ',' OPTIONALLY ENCLOSED BY '"' ESCAPED BY '"'
LINES TERMINATED BY '\n' IGNORE 1 ROWS
(customer_id,customer_unique_id,customer_zip_code_prefix,customer_city,@state)
SET customer_state = TRIM(TRAILING '\r' FROM @state);
SHOW WARNINGS LIMIT 20;
SELECT COUNT(*) AS imported_rows FROM customers;

-- Import products; expected source rows: 32951
LOAD DATA LOCAL INFILE 'D:/Work/E-Commmerce Project/DATSETINCSV/products.csv'
INTO TABLE products
CHARACTER SET utf8mb4
FIELDS TERMINATED BY ',' OPTIONALLY ENCLOSED BY '"' ESCAPED BY '"'
LINES TERMINATED BY '\n' IGNORE 1 ROWS
(product_id,@category,@name_len,@desc_len,@photos,@weight,@length,@height,@width)
SET product_category_name = NULLIF(TRIM(TRAILING '\r' FROM @category), ''),
    product_name_length = NULLIF(TRIM(TRAILING '\r' FROM @name_len), ''),
    product_description_length = NULLIF(TRIM(TRAILING '\r' FROM @desc_len), ''),
    product_photos_qty = NULLIF(TRIM(TRAILING '\r' FROM @photos), ''),
    product_weight_g = NULLIF(TRIM(TRAILING '\r' FROM @weight), ''),
    product_length_cm = NULLIF(TRIM(TRAILING '\r' FROM @length), ''),
    product_height_cm = NULLIF(TRIM(TRAILING '\r' FROM @height), ''),
    product_width_cm = NULLIF(TRIM(TRAILING '\r' FROM @width), '');
SHOW WARNINGS LIMIT 20;
SELECT COUNT(*) AS imported_rows FROM products;

-- Import sellers; expected source rows: 3095
LOAD DATA LOCAL INFILE 'D:/Work/E-Commmerce Project/DATSETINCSV/sellers.csv'
INTO TABLE sellers
CHARACTER SET utf8mb4
FIELDS TERMINATED BY ',' OPTIONALLY ENCLOSED BY '"' ESCAPED BY '"'
LINES TERMINATED BY '\n' IGNORE 1 ROWS
(seller_id,seller_zip_code_prefix,seller_city,@state)
SET seller_state = TRIM(TRAILING '\r' FROM @state);
SHOW WARNINGS LIMIT 20;
SELECT COUNT(*) AS imported_rows FROM sellers;

-- Import orders; expected source rows: 99441
LOAD DATA LOCAL INFILE 'D:/Work/E-Commmerce Project/DATSETINCSV/orders.csv'
INTO TABLE orders
CHARACTER SET utf8mb4
FIELDS TERMINATED BY ',' OPTIONALLY ENCLOSED BY '"' ESCAPED BY '"'
LINES TERMINATED BY '\n' IGNORE 1 ROWS
(order_id,customer_id,order_status,@purchase,@approved,@carrier,@delivered,@estimated)
SET order_purchase_timestamp = STR_TO_DATE(NULLIF(TRIM(TRAILING '\r' FROM @purchase), ''), '%Y-%m-%d %H:%i:%s'),
    order_approved_at = STR_TO_DATE(NULLIF(TRIM(TRAILING '\r' FROM @approved), ''), '%Y-%m-%d %H:%i:%s'),
    order_delivered_carrier_date = STR_TO_DATE(NULLIF(TRIM(TRAILING '\r' FROM @carrier), ''), '%Y-%m-%d %H:%i:%s'),
    order_delivered_customer_date = STR_TO_DATE(NULLIF(TRIM(TRAILING '\r' FROM @delivered), ''), '%Y-%m-%d %H:%i:%s'),
    order_estimated_delivery_date = STR_TO_DATE(NULLIF(LEFT(@estimated,10), ''), '%Y-%m-%d');
SHOW WARNINGS LIMIT 20;
SELECT COUNT(*) AS imported_rows FROM orders;

-- Import order_items; expected source rows: 112650
LOAD DATA LOCAL INFILE 'D:/Work/E-Commmerce Project/DATSETINCSV/order_items.csv'
INTO TABLE order_items
CHARACTER SET utf8mb4
FIELDS TERMINATED BY ',' OPTIONALLY ENCLOSED BY '"' ESCAPED BY '"'
LINES TERMINATED BY '\n' IGNORE 1 ROWS
(order_id,order_item_id,product_id,seller_id,shipping_limit_date,price,@last_value)
SET freight_value = NULLIF(TRIM(TRAILING '\r' FROM @last_value), '');
SHOW WARNINGS LIMIT 20;
SELECT COUNT(*) AS imported_rows FROM order_items;

-- Import order_payments; expected source rows: 103886
LOAD DATA LOCAL INFILE 'D:/Work/E-Commmerce Project/DATSETINCSV/order_payments.csv'
INTO TABLE order_payments
CHARACTER SET utf8mb4
FIELDS TERMINATED BY ',' OPTIONALLY ENCLOSED BY '"' ESCAPED BY '"'
LINES TERMINATED BY '\n' IGNORE 1 ROWS
(order_id,payment_sequential,payment_type,payment_installments,@last_value)
SET payment_value = NULLIF(TRIM(TRAILING '\r' FROM @last_value), '');
SHOW WARNINGS LIMIT 20;
SELECT COUNT(*) AS imported_rows FROM order_payments;

-- Import order_reviews; expected source rows: 99224
LOAD DATA LOCAL INFILE 'D:/Work/E-Commmerce Project/DATSETINCSV/order_reviews.csv'
INTO TABLE order_reviews
CHARACTER SET utf8mb4
FIELDS TERMINATED BY ',' OPTIONALLY ENCLOSED BY '"' ESCAPED BY '"'
LINES TERMINATED BY '\n' IGNORE 1 ROWS
(review_id,order_id,review_score,@comment_title,@comment_message,@creation_date,@answer_timestamp)
SET review_comment_title = NULLIF(@comment_title, ''),
    review_comment_message = NULLIF(@comment_message, ''),
    review_creation_date = STR_TO_DATE(LEFT(@creation_date,10), '%Y-%m-%d'),
    review_answer_timestamp = STR_TO_DATE(TRIM(TRAILING '\r' FROM @answer_timestamp), '%Y-%m-%d %H:%i:%s');
SHOW WARNINGS LIMIT 20;
SELECT COUNT(*) AS imported_rows FROM order_reviews;

-- Import product_category_name_translation; expected source rows: 71
LOAD DATA LOCAL INFILE 'D:/Work/E-Commmerce Project/DATSETINCSV/product_category_name_translation.csv'
INTO TABLE product_category_name_translation
CHARACTER SET utf8mb4
FIELDS TERMINATED BY ',' OPTIONALLY ENCLOSED BY '"' ESCAPED BY '"'
LINES TERMINATED BY '\n' IGNORE 1 ROWS
(product_category_name,@english_name)
SET product_category_name_english = TRIM(TRAILING '\r' FROM @english_name);
SHOW WARNINGS LIMIT 20;
SELECT COUNT(*) AS imported_rows FROM product_category_name_translation;

-- Project-defined translations for two missing source mappings.
INSERT INTO product_category_name_translation VALUES
('portateis_cozinha_e_preparadores_de_alimentos','portable_kitchen_appliances_and_food_processors'),
('pc_gamer','gaming_pcs');

-- Final record count reconciliation (eight checks).
SELECT 'customers' AS table_name, COUNT(*) AS actual_rows, 99441 AS expected_rows, IF(COUNT(*)=99441,'PASS','FAIL') AS status FROM customers
UNION ALL
SELECT 'products' AS table_name, COUNT(*) AS actual_rows, 32951 AS expected_rows, IF(COUNT(*)=32951,'PASS','FAIL') AS status FROM products
UNION ALL
SELECT 'sellers' AS table_name, COUNT(*) AS actual_rows, 3095 AS expected_rows, IF(COUNT(*)=3095,'PASS','FAIL') AS status FROM sellers
UNION ALL
SELECT 'orders' AS table_name, COUNT(*) AS actual_rows, 99441 AS expected_rows, IF(COUNT(*)=99441,'PASS','FAIL') AS status FROM orders
UNION ALL
SELECT 'order_items' AS table_name, COUNT(*) AS actual_rows, 112650 AS expected_rows, IF(COUNT(*)=112650,'PASS','FAIL') AS status FROM order_items
UNION ALL
SELECT 'order_payments' AS table_name, COUNT(*) AS actual_rows, 103886 AS expected_rows, IF(COUNT(*)=103886,'PASS','FAIL') AS status FROM order_payments
UNION ALL
SELECT 'order_reviews' AS table_name, COUNT(*) AS actual_rows, 99224 AS expected_rows, IF(COUNT(*)=99224,'PASS','FAIL') AS status FROM order_reviews
UNION ALL
SELECT 'product_category_name_translation' AS table_name, COUNT(*) AS actual_rows, 73 AS expected_rows, IF(COUNT(*)=73,'PASS','FAIL') AS status FROM product_category_name_translation;

-- Referential integrity (six checks; expected zero).
SELECT 'order_items without orders' AS validation_check, COUNT(*) AS issue_count FROM order_items a LEFT JOIN orders b ON a.order_id=b.order_id WHERE b.order_id IS NULL
UNION ALL
SELECT 'order_items without products' AS validation_check, COUNT(*) AS issue_count FROM order_items a LEFT JOIN products b ON a.product_id=b.product_id WHERE b.product_id IS NULL
UNION ALL
SELECT 'order_items without sellers' AS validation_check, COUNT(*) AS issue_count FROM order_items a LEFT JOIN sellers b ON a.seller_id=b.seller_id WHERE b.seller_id IS NULL
UNION ALL
SELECT 'order_payments without orders' AS validation_check, COUNT(*) AS issue_count FROM order_payments a LEFT JOIN orders b ON a.order_id=b.order_id WHERE b.order_id IS NULL
UNION ALL
SELECT 'order_reviews without orders' AS validation_check, COUNT(*) AS issue_count FROM order_reviews a LEFT JOIN orders b ON a.order_id=b.order_id WHERE b.order_id IS NULL
UNION ALL
SELECT 'orders without customers' AS validation_check, COUNT(*) AS issue_count FROM orders a LEFT JOIN customers b ON a.customer_id=b.customer_id WHERE b.customer_id IS NULL;

-- Key integrity (eight checks; expected zero).
SELECT 'customers' AS validation_check, COUNT(*)-COUNT(DISTINCT customer_id) AS issue_count FROM customers
UNION ALL
SELECT 'products' AS validation_check, COUNT(*)-COUNT(DISTINCT product_id) AS issue_count FROM products
UNION ALL
SELECT 'sellers' AS validation_check, COUNT(*)-COUNT(DISTINCT seller_id) AS issue_count FROM sellers
UNION ALL
SELECT 'orders' AS validation_check, COUNT(*)-COUNT(DISTINCT order_id) AS issue_count FROM orders
UNION ALL
SELECT 'order_items' AS validation_check, COUNT(*)-COUNT(DISTINCT order_id,order_item_id) AS issue_count FROM order_items
UNION ALL
SELECT 'order_payments' AS validation_check, COUNT(*)-COUNT(DISTINCT order_id,payment_sequential) AS issue_count FROM order_payments
UNION ALL
SELECT 'order_reviews' AS validation_check, COUNT(*)-COUNT(DISTINCT review_record_id) AS issue_count FROM order_reviews
UNION ALL
SELECT 'product_category_name_translation' AS validation_check, COUNT(*)-COUNT(DISTINCT product_category_name) AS issue_count FROM product_category_name_translation;

-- Numerical and location integrity (six checks; expected zero).
SELECT 'Invalid prices' AS validation_check, COUNT(*) AS issue_count FROM order_items WHERE price <= 0 OR price IS NULL
UNION ALL
SELECT 'Invalid freight' AS validation_check, COUNT(*) AS issue_count FROM order_items WHERE freight_value < 0 OR freight_value IS NULL
UNION ALL
SELECT 'Invalid payments' AS validation_check, COUNT(*) AS issue_count FROM order_payments WHERE payment_value < 0 OR payment_value IS NULL
UNION ALL
SELECT 'Invalid scores' AS validation_check, COUNT(*) AS issue_count FROM order_reviews WHERE review_score NOT BETWEEN 1 AND 5 OR review_score IS NULL
UNION ALL
SELECT 'Missing customer locations' AS validation_check, COUNT(*) AS issue_count FROM customers WHERE customer_city IS NULL OR TRIM(customer_city)='' OR customer_state IS NULL OR TRIM(customer_state)=''
UNION ALL
SELECT 'Missing seller locations' AS validation_check, COUNT(*) AS issue_count FROM sellers WHERE seller_city IS NULL OR TRIM(seller_city)='' OR seller_state IS NULL OR TRIM(seller_state)='';

-- Profiling and accepted exceptions: retain source records.
SELECT order_status, COUNT(*) AS orders FROM orders GROUP BY order_status;
SELECT COUNT(DISTINCT customer_unique_id) AS unique_customers FROM customers;
SELECT COUNT(*) AS reviews, COUNT(DISTINCT review_id) AS distinct_review_ids,
       COUNT(*)-COUNT(DISTINCT review_id) AS repeated_ids,
       SUM(review_creation_date IS NULL) AS missing_creation_dates,
       SUM(review_answer_timestamp IS NULL) AS missing_answer_dates,
       SUM(review_answer_timestamp < review_creation_date) AS invalid_date_sequence
FROM order_reviews;
SELECT COUNT(*) AS missing_categories FROM products
WHERE product_category_name IS NULL OR TRIM(product_category_name)='';
SELECT COUNT(*) AS untranslated_products FROM products p
LEFT JOIN product_category_name_translation t USING(product_category_name)
WHERE p.product_category_name IS NOT NULL AND TRIM(p.product_category_name)<>''
AND (t.product_category_name_english IS NULL OR TRIM(t.product_category_name_english)='');
SELECT COUNT(*) AS zero_payments FROM order_payments WHERE payment_value=0;
SELECT COUNT(*) AS zero_credit_installments FROM order_payments p JOIN orders o USING(order_id)
WHERE o.order_status='delivered' AND p.payment_type='credit_card' AND p.payment_installments=0;
SELECT COUNT(*) AS missing_delivery_dates FROM orders WHERE order_status='delivered' AND order_delivered_customer_date IS NULL;
SELECT COUNT(*) AS missing_stage_timestamps FROM orders WHERE order_status='delivered'
AND (order_purchase_timestamp IS NULL OR order_approved_at IS NULL OR order_delivered_carrier_date IS NULL OR order_delivered_customer_date IS NULL);
SELECT COUNT(*) AS invalid_stage_sequence FROM orders WHERE order_status='delivered'
AND order_purchase_timestamp IS NOT NULL AND order_approved_at IS NOT NULL AND order_delivered_carrier_date IS NOT NULL AND order_delivered_customer_date IS NOT NULL
AND (order_approved_at < order_purchase_timestamp OR order_delivered_carrier_date < order_approved_at OR order_delivered_customer_date < order_delivered_carrier_date);
SELECT COUNT(*) AS orders_without_items FROM orders o LEFT JOIN order_items i USING(order_id) WHERE i.order_id IS NULL;
SELECT COUNT(*) AS delivered_without_payments FROM orders o LEFT JOIN order_payments p USING(order_id) WHERE o.order_status='delivered' AND p.order_id IS NULL;
WITH items AS (SELECT order_id,SUM(price+freight_value) AS expected_value FROM order_items GROUP BY order_id),
payments AS (SELECT order_id,SUM(payment_value) AS recorded_value FROM order_payments GROUP BY order_id)
SELECT COUNT(*) AS mismatched_orders, SUM(ABS(ROUND(recorded_value-expected_value,2))) AS absolute_difference
FROM orders o JOIN items i USING(order_id) JOIN payments p USING(order_id)
WHERE o.order_status='delivered' AND ABS(ROUND(recorded_value-expected_value,2))>0.01;
-- Final sales reconciliation: expected 96478 orders, 110197 items, 13221498.11 revenue.
SELECT COUNT(DISTINCT o.order_id) AS delivered_orders, COUNT(*) AS items_sold,
SUM(i.price) AS merchandise_revenue FROM orders o JOIN order_items i USING(order_id) WHERE o.order_status='delivered';
-- End. Do not switch production KPI/EDA scripts to this schema until validated.
