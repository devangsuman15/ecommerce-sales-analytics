-- =====================================================
-- CONSOLIDATED BUSINESS KPI RECONCILIATION
-- Original Database: ecommerceanalytics
-- Rebuild Database: ecommerceanalytics_rebuild
-- =====================================================

WITH all_orders AS (
    SELECT
        'Original' AS db_source,
        CONVERT(order_id USING utf8mb4)
            COLLATE utf8mb4_unicode_ci AS order_id,
        CONVERT(customer_id USING utf8mb4)
            COLLATE utf8mb4_unicode_ci AS customer_id,
        CONVERT(order_status USING utf8mb4)
            COLLATE utf8mb4_unicode_ci AS order_status,
        order_purchase_timestamp,
        order_delivered_customer_date,
        order_estimated_delivery_date
    FROM ecommerceanalytics.orders

    UNION ALL

    SELECT
        'Rebuilt',
        CONVERT(order_id USING utf8mb4)
            COLLATE utf8mb4_unicode_ci,
        CONVERT(customer_id USING utf8mb4)
            COLLATE utf8mb4_unicode_ci,
        CONVERT(order_status USING utf8mb4)
            COLLATE utf8mb4_unicode_ci,
        order_purchase_timestamp,
        order_delivered_customer_date,
        order_estimated_delivery_date
    FROM ecommerceanalytics_rebuild.orders
),

all_customers AS (
    SELECT
        'Original' AS db_source,
        CONVERT(customer_id USING utf8mb4)
            COLLATE utf8mb4_unicode_ci AS customer_id,
        CONVERT(customer_unique_id USING utf8mb4)
            COLLATE utf8mb4_unicode_ci AS customer_unique_id
    FROM ecommerceanalytics.customers

    UNION ALL

    SELECT
        'Rebuilt',
        CONVERT(customer_id USING utf8mb4)
            COLLATE utf8mb4_unicode_ci,
        CONVERT(customer_unique_id USING utf8mb4)
            COLLATE utf8mb4_unicode_ci
    FROM ecommerceanalytics_rebuild.customers
),

all_items AS (
    SELECT
        'Original' AS db_source,
        CONVERT(order_id USING utf8mb4)
            COLLATE utf8mb4_unicode_ci AS order_id,
        price
    FROM ecommerceanalytics.order_items

    UNION ALL

    SELECT
        'Rebuilt',
        CONVERT(order_id USING utf8mb4)
            COLLATE utf8mb4_unicode_ci,
        price
    FROM ecommerceanalytics_rebuild.order_items
),

all_reviews AS (
    SELECT
        'Original' AS db_source,
        review_score
    FROM ecommerceanalytics.order_reviews

    UNION ALL

    SELECT
        'Rebuilt',
        review_score
    FROM ecommerceanalytics_rebuild.order_reviews
),

-- KPI 02 and KPI 06

order_metrics AS (
    SELECT
        db_source,
        COUNT(*) AS total_orders,
        SUM(order_status = 'delivered') AS delivered_orders,
        ROUND(
            SUM(order_status = 'canceled') * 100.0
            / NULLIF(COUNT(*), 0), 2
        ) AS cancellation_rate
    FROM all_orders
    GROUP BY db_source
),

-- KPI 03

customer_metrics AS (
    SELECT
        db_source,
        COUNT(DISTINCT customer_unique_id)
            AS total_customers
    FROM all_customers
    GROUP BY db_source
),

-- KPI 05

customer_frequency AS (
    SELECT
        o.db_source,
        c.customer_unique_id,
        COUNT(DISTINCT o.order_id) AS delivered_orders
    FROM all_orders o
    JOIN all_customers c
        ON o.db_source = c.db_source
        AND o.customer_id = c.customer_id
    WHERE o.order_status = 'delivered'
    GROUP BY
        o.db_source,
        c.customer_unique_id
),

repeat_metrics AS (
    SELECT
        db_source,
        ROUND(
            SUM(delivered_orders >= 2) * 100.0
            / NULLIF(COUNT(*), 0), 2
        ) AS repeat_customer_rate
    FROM customer_frequency
    GROUP BY db_source
),

-- KPI 01

revenue_metrics AS (
    SELECT
        o.db_source,
        ROUND(SUM(i.price), 2) AS total_revenue
    FROM all_orders o
    JOIN all_items i
        ON o.db_source = i.db_source
        AND o.order_id = i.order_id
    WHERE o.order_status = 'delivered'
    GROUP BY o.db_source
),

-- KPI 04

aov_metrics AS (
    SELECT
        r.db_source,
        ROUND(
            r.total_revenue
            / NULLIF(o.delivered_orders, 0), 2
        ) AS average_order_value
    FROM revenue_metrics r
    JOIN order_metrics o
        ON r.db_source = o.db_source
),

-- KPI 07

delivery_metrics AS (
    SELECT
        db_source,
        ROUND(
            AVG(
                TIMESTAMPDIFF(
                    SECOND,
                    order_purchase_timestamp,
                    order_delivered_customer_date
                ) / 86400.0
            ), 2
        ) AS average_delivery_time
    FROM all_orders
    WHERE order_status = 'delivered'
      AND order_purchase_timestamp IS NOT NULL
      AND order_delivered_customer_date IS NOT NULL
      AND order_delivered_customer_date
          >= order_purchase_timestamp
    GROUP BY db_source
),

-- KPI 08

late_metrics AS (
    SELECT
        db_source,
        ROUND(
            SUM(
                DATE(order_delivered_customer_date)
                > DATE(order_estimated_delivery_date)
            ) * 100.0 / NULLIF(COUNT(*), 0), 2
        ) AS late_delivery_rate
    FROM all_orders
    WHERE order_status = 'delivered'
      AND order_purchase_timestamp IS NOT NULL
      AND order_delivered_customer_date IS NOT NULL
      AND order_estimated_delivery_date IS NOT NULL
      AND order_delivered_customer_date
          >= order_purchase_timestamp
    GROUP BY db_source
),

-- KPI 09

review_metrics AS (
    SELECT
        db_source,
        ROUND(AVG(review_score), 2)
            AS average_review_score
    FROM all_reviews
    WHERE review_score BETWEEN 1 AND 5
    GROUP BY db_source
),

-- KPI 10

monthly_sales AS (
    SELECT
        o.db_source,
        DATE_FORMAT(
            o.order_purchase_timestamp, '%Y-%m'
        ) AS sales_month,
        SUM(i.price) AS monthly_revenue
    FROM all_orders o
    JOIN all_items i
        ON o.db_source = i.db_source
        AND o.order_id = i.order_id
    WHERE o.order_status = 'delivered'
    GROUP BY
        o.db_source,
        sales_month
),

monthly_comparison AS (
    SELECT
        db_source,
        sales_month,
        monthly_revenue,
        LAG(sales_month) OVER (
            PARTITION BY db_source
            ORDER BY sales_month
        ) AS previous_month,
        LAG(monthly_revenue) OVER (
            PARTITION BY db_source
            ORDER BY sales_month
        ) AS previous_revenue
    FROM monthly_sales
),

growth_metrics AS (
    SELECT
        db_source,
        ROUND(
            CASE
                WHEN PERIOD_DIFF(
                    REPLACE(sales_month, '-', ''),
                    REPLACE(previous_month, '-', '')
                ) = 1
                THEN
                    (monthly_revenue - previous_revenue)
                    * 100.0
                    / NULLIF(previous_revenue, 0)
                ELSE NULL
            END, 2
        ) AS monthly_sales_growth
    FROM monthly_comparison
    WHERE sales_month = '2018-08'
),

-- Consolidate all 10 KPIs

kpi_results AS (
    SELECT
        db_source,
        1 AS kpi_id,
        'Total Revenue' AS kpi_name,
        total_revenue AS kpi_value
    FROM revenue_metrics

    UNION ALL

    SELECT
        db_source,
        2,
        'Total Orders',
        total_orders
    FROM order_metrics

    UNION ALL

    SELECT
        db_source,
        3,
        'Total Customers',
        total_customers
    FROM customer_metrics

    UNION ALL

    SELECT
        db_source,
        4,
        'Average Order Value',
        average_order_value
    FROM aov_metrics

    UNION ALL

    SELECT
        db_source,
        5,
        'Repeat Customer Rate (%)',
        repeat_customer_rate
    FROM repeat_metrics

    UNION ALL

    SELECT
        db_source,
        6,
        'Cancellation Rate (%)',
        cancellation_rate
    FROM order_metrics

    UNION ALL

    SELECT
        db_source,
        7,
        'Average Delivery Time (Days)',
        average_delivery_time
    FROM delivery_metrics

    UNION ALL

    SELECT
        db_source,
        8,
        'Late Delivery Rate (%)',
        late_delivery_rate
    FROM late_metrics

    UNION ALL

    SELECT
        db_source,
        9,
        'Average Review Score',
        average_review_score
    FROM review_metrics

    UNION ALL

    SELECT
        db_source,
        10,
        'Monthly Sales Growth (%)',
        monthly_sales_growth
    FROM growth_metrics
),

-- Compare original and rebuilt KPI values

reconciliation AS (
    SELECT
        kpi_id,
        kpi_name,
        MAX(
            CASE
                WHEN db_source = 'Original'
                THEN kpi_value
            END
        ) AS original_value,
        MAX(
            CASE
                WHEN db_source = 'Rebuilt'
                THEN kpi_value
            END
        ) AS rebuilt_value
    FROM kpi_results
    GROUP BY
        kpi_id,
        kpi_name
)

-- Final reconciliation output

SELECT
    kpi_id,
    kpi_name,
    ROUND(original_value, 2) AS original_value,
    ROUND(rebuilt_value, 2) AS rebuilt_value,
    ROUND(
        rebuilt_value - original_value, 2
    ) AS difference,
    CASE
        WHEN original_value = rebuilt_value
        THEN 'PASS'
        ELSE 'FAIL'
    END AS reconciliation_status
FROM reconciliation
ORDER BY kpi_id;