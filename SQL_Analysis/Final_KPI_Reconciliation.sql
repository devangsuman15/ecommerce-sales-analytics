USE ecommerceanalytics;

WITH customer_order_counts AS (
    SELECT
        c.customer_unique_id,
        COUNT(DISTINCT o.order_id) AS order_count
    FROM customers c
    INNER JOIN orders o
        ON c.customer_id = o.customer_id
    GROUP BY c.customer_unique_id
)
SELECT
    COUNT(*) AS total_customers,
    SUM(CASE
        WHEN order_count > 1 THEN 1
        ELSE 0
    END) AS repeat_customers,
    SUM(CASE
        WHEN order_count = 1 THEN 1
        ELSE 0
    END) AS one_time_customers,
    ROUND(
        100.0 * SUM(CASE
            WHEN order_count > 1 THEN 1
            ELSE 0
        END) / NULLIF(COUNT(*), 0),
        2
    ) AS repeat_customer_rate
FROM customer_order_counts;

USE ecommerceanalytics;

WITH customer_order_counts AS (
    SELECT
        c.customer_unique_id,
        COUNT(DISTINCT o.order_id) AS total_orders,
        COUNT(DISTINCT CASE
            WHEN o.order_status = 'delivered'
            THEN o.order_id
        END) AS delivered_orders
    FROM customers c
    INNER JOIN orders o
        ON c.customer_id = o.customer_id
    GROUP BY c.customer_unique_id
)
SELECT
    COUNT(*) AS total_customers,

    SUM(total_orders > 1)
        AS repeat_customers_all_orders,

    SUM(delivered_orders > 1)
        AS repeat_customers_delivered_orders,

    SUM(delivered_orders > 0)
        AS delivered_customers,

    ROUND(
        100.0 * SUM(total_orders > 1)
        / NULLIF(COUNT(*), 0),
        2
    ) AS repeat_rate_all_orders,

    ROUND(
        100.0 * SUM(delivered_orders > 1)
        / NULLIF(COUNT(*), 0),
        2
    ) AS delivered_repeat_rate_all_customers,

    ROUND(
        100.0 * SUM(delivered_orders > 1)
        / NULLIF(SUM(delivered_orders > 0), 0),
        2
    ) AS delivered_repeat_rate_delivered_customers

FROM customer_order_counts;

USE ecommerceanalytics;

WITH delivered_customer_orders AS (
    SELECT
        c.customer_unique_id,
        COUNT(DISTINCT o.order_id) AS delivered_orders
    FROM customers c
    INNER JOIN orders o
        ON c.customer_id = o.customer_id
    WHERE o.order_status = 'delivered'
    GROUP BY c.customer_unique_id
)
SELECT
    COUNT(*) AS delivered_customers,

    SUM(delivered_orders >= 2)
        AS repeat_customers,

    SUM(delivered_orders = 1)
        AS one_time_customers,

    ROUND(
        100.0 * SUM(delivered_orders >= 2)
        / NULLIF(COUNT(*), 0),
        2
    ) AS repeat_customer_rate,

    ROUND(
        100.0 * SUM(delivered_orders = 1)
        / NULLIF(COUNT(*), 0),
        2
    ) AS one_time_customer_rate

FROM delivered_customer_orders;

USE ecommerceanalytics;

WITH delivered_customer_orders AS (
    SELECT
        c.customer_unique_id,
        COUNT(DISTINCT o.order_id) AS delivered_orders
    FROM customers c
    INNER JOIN orders o
        ON c.customer_id = o.customer_id
    WHERE o.order_status = 'delivered'
    GROUP BY c.customer_unique_id
)
SELECT
    COUNT(*) AS delivered_customers,

    SUM(delivered_orders >= 2)
        AS repeat_customers,

    SUM(delivered_orders = 1)
        AS one_time_customers,

    ROUND(
        100.0 * SUM(delivered_orders >= 2)
        / NULLIF(COUNT(*), 0),
        2
    ) AS repeat_customer_rate,

    ROUND(
        100.0 * SUM(delivered_orders = 1)
        / NULLIF(COUNT(*), 0),
        2
    ) AS one_time_customer_rate

FROM delivered_customer_orders;


USE ecommerceanalytics;

SELECT
    (SELECT COUNT(*)
     FROM sellers) AS registered_sellers,

    COUNT(DISTINCT oi.seller_id)
        AS active_sellers,

    ROUND(
        SUM(oi.price) /
        NULLIF(COUNT(DISTINCT oi.seller_id), 0),
        2
    ) AS revenue_per_seller,

    (SELECT ROUND(SUM(payment_value), 2)
     FROM order_payments) AS total_payment_value,

    (SELECT ROUND(AVG(payment_installments), 2)
     FROM order_payments) AS average_installments,

    (SELECT COUNT(DISTINCT order_id)
     FROM order_payments) AS payment_orders

FROM order_items oi
INNER JOIN orders o
    ON oi.order_id = o.order_id
WHERE o.order_status = 'delivered';


USE ecommerceanalytics;

SELECT
    COUNT(DISTINCT oi.order_id)
        AS delivered_orders_with_items,

    ROUND(SUM(oi.freight_value), 2)
        AS total_freight_cost,

    ROUND(
        SUM(oi.freight_value) /
        NULLIF(COUNT(DISTINCT oi.order_id), 0),
        2
    ) AS average_freight_cost,

    ROUND(
        100.0 * SUM(oi.freight_value) /
        NULLIF(SUM(oi.price), 0),
        2
    ) AS freight_to_revenue_ratio

FROM order_items oi
INNER JOIN orders o
    ON oi.order_id = o.order_id
WHERE o.order_status = 'delivered';

USE ecommerceanalytics;

SELECT
    COUNT(*) AS valid_delivery_orders,

    SUM(CASE
        WHEN DATEDIFF(
            order_delivered_customer_date,
            order_estimated_delivery_date
        ) <= 0 THEN 1
        ELSE 0
    END) AS on_time_orders,

    SUM(CASE
        WHEN DATEDIFF(
            order_delivered_customer_date,
            order_estimated_delivery_date
        ) > 0 THEN 1
        ELSE 0
    END) AS late_orders,

    ROUND(
        100.0 * SUM(CASE
            WHEN DATEDIFF(
                order_delivered_customer_date,
                order_estimated_delivery_date
            ) <= 0 THEN 1
            ELSE 0
        END) / NULLIF(COUNT(*), 0),
        2
    ) AS on_time_delivery_rate,

    ROUND(
        100.0 * SUM(CASE
            WHEN DATEDIFF(
                order_delivered_customer_date,
                order_estimated_delivery_date
            ) > 0 THEN 1
            ELSE 0
        END) / NULLIF(COUNT(*), 0),
        2
    ) AS late_delivery_rate,

    ROUND(
        AVG(CASE
            WHEN DATEDIFF(
                order_delivered_customer_date,
                order_estimated_delivery_date
            ) > 0
            THEN DATEDIFF(
                order_delivered_customer_date,
                order_estimated_delivery_date
            )
        END),
        2
    ) AS average_delay_days

FROM orders
WHERE order_status = 'delivered'
    AND order_purchase_timestamp IS NOT NULL
    AND order_delivered_customer_date IS NOT NULL
    AND order_estimated_delivery_date IS NOT NULL
    AND order_delivered_customer_date
        >= order_purchase_timestamp;
        
        USE ecommerceanalytics;

SELECT
    COUNT(*) AS total_reviews,

    ROUND(AVG(review_score), 2)
        AS average_review_score,

    SUM(CASE
        WHEN review_score IN (4, 5) THEN 1
        ELSE 0
    END) AS positive_reviews,

    SUM(CASE
        WHEN review_score = 3 THEN 1
        ELSE 0
    END) AS neutral_reviews,

    SUM(CASE
        WHEN review_score IN (1, 2) THEN 1
        ELSE 0
    END) AS negative_reviews,

    ROUND(
        100.0 * SUM(CASE
            WHEN review_score IN (4, 5) THEN 1
            ELSE 0
        END) / NULLIF(COUNT(*), 0),
        2
    ) AS positive_review_rate,

    ROUND(
        100.0 * SUM(CASE
            WHEN review_score = 3 THEN 1
            ELSE 0
        END) / NULLIF(COUNT(*), 0),
        2
    ) AS neutral_review_rate,

    ROUND(
        100.0 * SUM(CASE
            WHEN review_score IN (1, 2) THEN 1
            ELSE 0
        END) / NULLIF(COUNT(*), 0),
        2
    ) AS negative_review_rate

FROM order_reviews
WHERE review_score BETWEEN 1 AND 5;

USE ecommerceanalytics;

WITH delivery_classification AS (
    SELECT
        order_id,
        CASE
            WHEN DATEDIFF(
                order_delivered_customer_date,
                order_estimated_delivery_date
            ) > 0 THEN 'Late'
            ELSE 'On-Time'
        END AS delivery_performance
    FROM orders
    WHERE order_status = 'delivered'
        AND order_delivered_customer_date IS NOT NULL
        AND order_estimated_delivery_date IS NOT NULL
)
SELECT
    d.delivery_performance,
    COUNT(*) AS total_reviews,
    ROUND(AVG(r.review_score), 2)
        AS average_review_score
FROM delivery_classification d
INNER JOIN order_reviews r
    ON d.order_id = r.order_id
WHERE r.review_score BETWEEN 1 AND 5
GROUP BY d.delivery_performance
ORDER BY average_review_score DESC;