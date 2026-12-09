-- ============================================
-- PROJECT: E-COMMERCE SALES ANALYTICS
-- PHASE 2: BUSINESS KPI ANALYSIS
-- ============================================

USE ecommerceanalytics;

-- KPI-01: Total Revenue

SELECT
    ROUND(SUM(i.price), 2) AS total_revenue
FROM order_items i
INNER JOIN orders o
    ON i.order_id = o.order_id
WHERE o.order_status = 'delivered';

-- KPI-02: Total Orders

SELECT
    COUNT(DISTINCT order_id) AS total_orders,

    COUNT(DISTINCT CASE
        WHEN order_status = 'delivered'
        THEN order_id
    END) AS delivered_orders,

    ROUND(
        COUNT(DISTINCT CASE
            WHEN order_status = 'delivered'
            THEN order_id
        END) * 100.0 / COUNT(DISTINCT order_id),
        2
    ) AS delivery_success_rate

FROM orders;

-- KPI-03: Total Customers

SELECT
    COUNT(DISTINCT c.customer_unique_id)
        AS total_unique_customers,

    COUNT(DISTINCT CASE
        WHEN o.order_status = 'delivered'
        THEN c.customer_unique_id
    END) AS delivered_customers

FROM customers c
INNER JOIN orders o
    ON c.customer_id = o.customer_id;
    
    -- KPI-04: Average Order Value (AOV)

SELECT
    ROUND(SUM(i.price), 2) AS total_revenue,

    COUNT(DISTINCT o.order_id) AS delivered_orders,

    ROUND(
        SUM(i.price) /
        NULLIF(COUNT(DISTINCT o.order_id), 0),
        2
    ) AS average_order_value

FROM order_items i
INNER JOIN orders o
    ON i.order_id = o.order_id
WHERE o.order_status = 'delivered';

-- KPI-05: Repeat Customer Rate

WITH customer_order_counts AS (
    SELECT
        c.customer_unique_id,
        COUNT(DISTINCT o.order_id) AS total_orders
    FROM customers c
    INNER JOIN orders o
        ON c.customer_id = o.customer_id
    WHERE o.order_status = 'delivered'
    GROUP BY c.customer_unique_id
)

SELECT
    COUNT(*) AS total_customers,

    SUM(CASE
        WHEN total_orders = 1
        THEN 1 ELSE 0
    END) AS one_time_customers,

    SUM(CASE
        WHEN total_orders > 1
        THEN 1 ELSE 0
    END) AS repeat_customers,

    ROUND(
        SUM(CASE
            WHEN total_orders > 1
            THEN 1 ELSE 0
        END) * 100.0 / NULLIF(COUNT(*), 0),
        2
    ) AS repeat_customer_rate

FROM customer_order_counts;

-- KPI-06: Order Cancellation Rate

SELECT
    COUNT(*) AS total_orders,

    SUM(CASE
        WHEN order_status = 'canceled'
        THEN 1 ELSE 0
    END) AS cancelled_orders,

    ROUND(
        SUM(CASE
            WHEN order_status = 'canceled'
            THEN 1 ELSE 0
        END) * 100.0 / NULLIF(COUNT(*), 0),
        2
    ) AS cancellation_rate

FROM orders;

-- KPI-07: Average Delivery Time

SELECT
    COUNT(*) AS valid_delivered_orders,

    ROUND(
        AVG(
            TIMESTAMPDIFF(
                SECOND,
                order_purchase_timestamp,
                order_delivered_customer_date
            ) / 86400.0
        ),
        2
    ) AS average_delivery_days

FROM orders

WHERE order_status = 'delivered'
    AND order_purchase_timestamp IS NOT NULL
    AND order_delivered_customer_date IS NOT NULL
    AND order_delivered_customer_date
        >= order_purchase_timestamp;
        
        -- KPI-08: Late Delivery Rate

SELECT
    COUNT(*) AS valid_delivered_orders,

    SUM(CASE
        WHEN DATE(order_delivered_customer_date)
            <= DATE(order_estimated_delivery_date)
        THEN 1 ELSE 0
    END) AS on_time_orders,

    SUM(CASE
        WHEN DATE(order_delivered_customer_date)
            > DATE(order_estimated_delivery_date)
        THEN 1 ELSE 0
    END) AS late_delivered_orders,

    ROUND(
        SUM(CASE
            WHEN DATE(order_delivered_customer_date)
                > DATE(order_estimated_delivery_date)
            THEN 1 ELSE 0
        END) * 100.0 / NULLIF(COUNT(*), 0),
        2
    ) AS late_delivery_rate

FROM orders

WHERE order_status = 'delivered'
    AND order_purchase_timestamp IS NOT NULL
    AND order_delivered_customer_date IS NOT NULL
    AND order_estimated_delivery_date IS NOT NULL
    AND order_delivered_customer_date
        >= order_purchase_timestamp;
        
        -- KPI-09: Average Customer Review Score

SELECT
    COUNT(*) AS total_reviews,

    ROUND(AVG(review_score), 2)
        AS average_review_score,

    SUM(CASE
        WHEN review_score >= 4
        THEN 1 ELSE 0
    END) AS positive_reviews,

    SUM(CASE
        WHEN review_score = 3
        THEN 1 ELSE 0
    END) AS neutral_reviews,

    SUM(CASE
        WHEN review_score <= 2
        THEN 1 ELSE 0
    END) AS negative_reviews,

    ROUND(
        SUM(CASE
            WHEN review_score >= 4
            THEN 1 ELSE 0
        END) * 100.0 / NULLIF(COUNT(*), 0),
        2
    ) AS positive_review_rate

FROM order_reviews

WHERE review_score BETWEEN 1 AND 5;

-- KPI-10: Monthly Sales Growth

WITH monthly_sales AS (
    SELECT
        DATE_FORMAT(
            o.order_purchase_timestamp, '%Y-%m'
        ) AS sales_month,
        SUM(i.price) AS monthly_revenue
    FROM orders o
    INNER JOIN order_items i
        ON o.order_id = i.order_id
    WHERE o.order_status = 'delivered'
    GROUP BY DATE_FORMAT(
        o.order_purchase_timestamp, '%Y-%m'
    )
),

monthly_comparison AS (
    SELECT
        sales_month,
        monthly_revenue,

        LAG(sales_month) OVER (
            ORDER BY sales_month
        ) AS previous_month,

        LAG(monthly_revenue) OVER (
            ORDER BY sales_month
        ) AS previous_revenue

    FROM monthly_sales
),

validated_comparison AS (
    SELECT
        sales_month,
        monthly_revenue,

        CASE
            WHEN PERIOD_DIFF(
                REPLACE(sales_month, '-', ''),
                REPLACE(previous_month, '-', '')
            ) = 1
            THEN previous_revenue
            ELSE NULL
        END AS previous_month_revenue

    FROM monthly_comparison
)

SELECT
    sales_month,
    ROUND(monthly_revenue, 2) AS monthly_revenue,
    ROUND(previous_month_revenue, 2)
        AS previous_month_revenue,

    ROUND(
        (monthly_revenue - previous_month_revenue)
        * 100.0 / NULLIF(previous_month_revenue, 0),
        2
    ) AS monthly_growth_rate

FROM validated_comparison
ORDER BY sales_month;