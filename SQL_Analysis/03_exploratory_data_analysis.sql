-- =============================================
-- PROJECT: E-Commerce Sales Analytics
-- PHASE 3: Exploratory Data Analysis (EDA)
-- =============================================

USE ecommerceanalytics;
-- =============================================
-- EDA-01: Sales Trend Analysis
-- =============================================

-- EDA-01.1: Yearly Sales Performance

SELECT
    YEAR(o.order_purchase_timestamp) AS sales_year,

    ROUND(SUM(i.price), 2) AS total_revenue,

    COUNT(DISTINCT o.order_id) AS total_orders,

    COUNT(DISTINCT c.customer_unique_id)
        AS total_customers,

    ROUND(
        SUM(i.price) /
        NULLIF(COUNT(DISTINCT o.order_id), 0),
        2
    ) AS average_order_value

FROM orders o

INNER JOIN order_items i
    ON o.order_id = i.order_id

INNER JOIN customers c
    ON o.customer_id = c.customer_id

WHERE o.order_status = 'delivered'

GROUP BY YEAR(o.order_purchase_timestamp)

ORDER BY sales_year;

-- EDA-01.2: Year-over-Year Sales Growth
-- Comparable Period: January to August

WITH yearly_sales AS (
    SELECT
        YEAR(o.order_purchase_timestamp)
            AS sales_year,

        SUM(i.price) AS total_revenue,

        COUNT(DISTINCT o.order_id)
            AS total_orders

    FROM orders o

    INNER JOIN order_items i
        ON o.order_id = i.order_id

    WHERE o.order_status = 'delivered'
        AND YEAR(o.order_purchase_timestamp)
            IN (2017, 2018)
        AND MONTH(o.order_purchase_timestamp)
            BETWEEN 1 AND 8

    GROUP BY YEAR(o.order_purchase_timestamp)
),

yearly_comparison AS (
    SELECT
        sales_year,
        total_revenue,
        total_orders,

        LAG(total_revenue) OVER (
            ORDER BY sales_year
        ) AS previous_year_revenue,

        LAG(total_orders) OVER (
            ORDER BY sales_year
        ) AS previous_year_orders

    FROM yearly_sales
)

SELECT
    sales_year,

    ROUND(total_revenue, 2)
        AS total_revenue,

    ROUND(previous_year_revenue, 2)
        AS previous_year_revenue,

    ROUND(
        (total_revenue - previous_year_revenue)
        * 100.0 / NULLIF(previous_year_revenue, 0),
        2
    ) AS yoy_revenue_growth,

    total_orders,

    previous_year_orders,

    ROUND(
        (total_orders - previous_year_orders)
        * 100.0 / NULLIF(previous_year_orders, 0),
        2
    ) AS yoy_order_growth

FROM yearly_comparison

ORDER BY sales_year;

-- EDA-01.3: Monthly Sales and Order Performance

SELECT
    DATE_FORMAT(
        o.order_purchase_timestamp, '%Y-%m'
    ) AS sales_month,

    ROUND(SUM(i.price), 2)
        AS monthly_revenue,

    COUNT(DISTINCT o.order_id)
        AS total_orders,

    COUNT(DISTINCT c.customer_unique_id)
        AS total_customers,

    SUM(i.price IS NOT NULL)
        AS total_items_sold,

    ROUND(
        SUM(i.price) /
        NULLIF(COUNT(DISTINCT o.order_id), 0),
        2
    ) AS average_order_value

FROM orders o

INNER JOIN order_items i
    ON o.order_id = i.order_id

INNER JOIN customers c
    ON o.customer_id = c.customer_id

WHERE o.order_status = 'delivered'

GROUP BY DATE_FORMAT(
    o.order_purchase_timestamp, '%Y-%m'
)

ORDER BY sales_month;

-- =============================================
-- EDA-02: Product Category Analysis
-- =============================================

-- EDA-02.1: Product Category Revenue Performance

WITH category_sales AS (
    SELECT
        COALESCE(
            t.product_category_name_english,
            'Unknown'
        ) AS product_category,

        SUM(i.price) AS total_revenue,

        COUNT(DISTINCT o.order_id)
            AS total_orders,

        COUNT(*) AS total_items_sold,

        COUNT(DISTINCT p.product_id)
            AS unique_products

    FROM order_items i

    INNER JOIN orders o
        ON i.order_id = o.order_id

    INNER JOIN products p
        ON i.product_id = p.product_id

    LEFT JOIN product_category_name_translation t
        ON p.product_category_name
            = t.product_category_name

    WHERE o.order_status = 'delivered'

    GROUP BY COALESCE(
        t.product_category_name_english,
        'Unknown'
    )
)

SELECT
    DENSE_RANK() OVER (
        ORDER BY total_revenue DESC
    ) AS revenue_rank,

    product_category,

    ROUND(total_revenue, 2)
        AS total_revenue,

    total_orders,

    total_items_sold,

    unique_products,

    ROUND(
        total_revenue * 100.0 /
        NULLIF(SUM(total_revenue) OVER (), 0),
        2
    ) AS revenue_contribution_pct

FROM category_sales

ORDER BY revenue_rank, product_category;

-- EDA-02.2: Product Category Pricing
-- and Sales Volume Analysis

SELECT
    COALESCE(
        t.product_category_name_english,
        'Unknown'
    ) AS product_category,

    ROUND(SUM(i.price), 2)
        AS total_revenue,

    COUNT(*) AS total_items_sold,

    ROUND(AVG(i.price), 2)
        AS average_selling_price,

    ROUND(MIN(i.price), 2)
        AS minimum_selling_price,

    ROUND(MAX(i.price), 2)
        AS maximum_selling_price,

    COUNT(DISTINCT o.order_id)
        AS total_orders,

    ROUND(
        SUM(i.price) /
        NULLIF(COUNT(DISTINCT o.order_id), 0),
        2
    ) AS revenue_per_category_order

FROM order_items i

INNER JOIN orders o
    ON i.order_id = o.order_id

INNER JOIN products p
    ON i.product_id = p.product_id

LEFT JOIN product_category_name_translation t
    ON p.product_category_name
        = t.product_category_name

WHERE o.order_status = 'delivered'

GROUP BY COALESCE(
    t.product_category_name_english,
    'Unknown'
)

ORDER BY total_revenue DESC;

-- EDA-02.3: Product Category Growth Performance
-- Comparable Period: January to August

WITH category_growth AS (
    SELECT
        COALESCE(
            t.product_category_name_english,
            'Unknown'
        ) AS product_category,

        SUM(
            CASE
                WHEN YEAR(o.order_purchase_timestamp) = 2017
                THEN i.price
                ELSE 0
            END
        ) AS revenue_2017,

        SUM(
            CASE
                WHEN YEAR(o.order_purchase_timestamp) = 2018
                THEN i.price
                ELSE 0
            END
        ) AS revenue_2018

    FROM order_items i

    INNER JOIN orders o
        ON i.order_id = o.order_id

    INNER JOIN products p
        ON i.product_id = p.product_id

    LEFT JOIN product_category_name_translation t
        ON p.product_category_name
            = t.product_category_name

    WHERE o.order_status = 'delivered'

        AND YEAR(o.order_purchase_timestamp)
            IN (2017, 2018)

        AND MONTH(o.order_purchase_timestamp)
            BETWEEN 1 AND 8

    GROUP BY COALESCE(
        t.product_category_name_english,
        'Unknown'
    )
)

SELECT
    product_category,

    ROUND(revenue_2017, 2)
        AS revenue_2017,

    ROUND(revenue_2018, 2)
        AS revenue_2018,

    ROUND(revenue_2018 - revenue_2017, 2)
        AS revenue_change,

    ROUND(
        (revenue_2018 - revenue_2017)
        * 100.0 / NULLIF(revenue_2017, 0),
        2
    ) AS yoy_growth_pct,

    CASE
        WHEN revenue_2017 = 0
            AND revenue_2018 > 0
            THEN 'New Sales Activity'

        WHEN revenue_2017 > 0
            AND revenue_2018 = 0
            THEN 'No Sales in 2018'

        WHEN revenue_2018 > revenue_2017
            THEN 'Growing'

        WHEN revenue_2018 < revenue_2017
            THEN 'Declining'

        ELSE 'Stable'

    END AS growth_status

FROM category_growth

ORDER BY revenue_change DESC;

-- =============================================
-- EDA-03: Product Performance Analysis
-- =============================================

-- EDA-03.1: Top 10 Products by Revenue

SELECT
    p.product_id,

    COALESCE(
        t.product_category_name_english,
        'Unknown'
    ) AS product_category,

    ROUND(SUM(i.price), 2)
        AS total_revenue,

    COUNT(*) AS total_items_sold,

    COUNT(DISTINCT o.order_id)
        AS total_orders,

    ROUND(AVG(i.price), 2)
        AS average_selling_price,

    COUNT(DISTINCT i.seller_id)
        AS total_sellers

FROM order_items i

INNER JOIN orders o
    ON i.order_id = o.order_id

INNER JOIN products p
    ON i.product_id = p.product_id

LEFT JOIN product_category_name_translation t
    ON p.product_category_name
        = t.product_category_name

WHERE o.order_status = 'delivered'

GROUP BY
    p.product_id,
    COALESCE(
        t.product_category_name_english,
        'Unknown'
    )

ORDER BY total_revenue DESC, p.product_id

LIMIT 10;

-- EDA-03.2: Best-Selling Products by Sales Volume

SELECT
    p.product_id,

    COALESCE(
        t.product_category_name_english,
        'Unknown'
    ) AS product_category,

    COUNT(*) AS total_items_sold,

    COUNT(DISTINCT o.order_id)
        AS total_orders,

    ROUND(SUM(i.price), 2)
        AS total_revenue,

    ROUND(AVG(i.price), 2)
        AS average_selling_price,

    COUNT(DISTINCT i.seller_id)
        AS total_sellers,

    ROUND(
        COUNT(*) * 1.0 /
        NULLIF(COUNT(DISTINCT o.order_id), 0),
        2
    ) AS average_units_per_order

FROM order_items i

INNER JOIN orders o
    ON i.order_id = o.order_id

INNER JOIN products p
    ON i.product_id = p.product_id

LEFT JOIN product_category_name_translation t
    ON p.product_category_name
        = t.product_category_name

WHERE o.order_status = 'delivered'

GROUP BY
    p.product_id,
    COALESCE(
        t.product_category_name_english,
        'Unknown'
    )

ORDER BY
    total_items_sold DESC,
    total_revenue DESC,
    p.product_id

LIMIT 10;

-- EDA-03.3: Product Sales Segmentation

WITH product_sales AS (
    SELECT
        i.product_id,

        SUM(i.price) AS total_revenue,

        COUNT(*) AS total_items_sold

    FROM order_items i

    INNER JOIN orders o
        ON i.order_id = o.order_id

    WHERE o.order_status = 'delivered'

    GROUP BY i.product_id
),

product_benchmarks AS (
    SELECT
        AVG(total_revenue)
            AS avg_product_revenue,

        AVG(total_items_sold)
            AS avg_product_volume

    FROM product_sales
),

product_segments AS (
    SELECT
        ps.product_id,
        ps.total_revenue,
        ps.total_items_sold,

        CASE
            WHEN ps.total_revenue >= pb.avg_product_revenue
                AND ps.total_items_sold >= pb.avg_product_volume
                THEN 'Star Products'

            WHEN ps.total_revenue >= pb.avg_product_revenue
                AND ps.total_items_sold < pb.avg_product_volume
                THEN 'Revenue Leaders'

            WHEN ps.total_revenue < pb.avg_product_revenue
                AND ps.total_items_sold >= pb.avg_product_volume
                THEN 'Volume Drivers'

            ELSE 'Low Performers'

        END AS product_segment

    FROM product_sales ps

    CROSS JOIN product_benchmarks pb
)

SELECT
    product_segment,

    COUNT(*) AS total_products,

    ROUND(SUM(total_revenue), 2)
        AS segment_revenue,

    SUM(total_items_sold)
        AS segment_items_sold,

    ROUND(AVG(total_revenue), 2)
        AS avg_revenue_per_product,

    ROUND(
        COUNT(*) * 100.0 /
        NULLIF(SUM(COUNT(*)) OVER (), 0),
        2
    ) AS product_contribution_pct,

    ROUND(
        SUM(total_revenue) * 100.0 /
        NULLIF(SUM(SUM(total_revenue)) OVER (), 0),
        2
    ) AS revenue_contribution_pct

FROM product_segments

GROUP BY product_segment

ORDER BY segment_revenue DESC;

-- =============================================
-- EDA-04: Geographical Analysis
-- =============================================

-- EDA-04.1: State-wise Sales Performance

WITH state_sales AS (
    SELECT
        c.customer_state,

        SUM(i.price) AS total_revenue,

        COUNT(DISTINCT o.order_id)
            AS total_orders,

        COUNT(DISTINCT c.customer_unique_id)
            AS total_customers,

        COUNT(*) AS total_items_sold

    FROM orders o

    INNER JOIN customers c
        ON o.customer_id = c.customer_id

    INNER JOIN order_items i
        ON o.order_id = i.order_id

    WHERE o.order_status = 'delivered'

    GROUP BY c.customer_state
)

SELECT
    DENSE_RANK() OVER (
        ORDER BY total_revenue DESC
    ) AS revenue_rank,

    customer_state,

    ROUND(total_revenue, 2)
        AS total_revenue,

    total_orders,

    total_customers,

    total_items_sold,

    ROUND(
        total_revenue /
        NULLIF(total_orders, 0),
        2
    ) AS average_order_value,

    ROUND(
        total_revenue * 100.0 /
        NULLIF(SUM(total_revenue) OVER (), 0),
        2
    ) AS revenue_contribution_pct

FROM state_sales

ORDER BY revenue_rank, customer_state;

-- EDA-04.2: City-wise Sales Performance

WITH city_sales AS (
    SELECT
        c.customer_city,
        c.customer_state,

        SUM(i.price) AS total_revenue,

        COUNT(DISTINCT o.order_id)
            AS total_orders,

        COUNT(DISTINCT c.customer_unique_id)
            AS total_customers,

        COUNT(*) AS total_items_sold

    FROM orders o

    INNER JOIN customers c
        ON o.customer_id = c.customer_id

    INNER JOIN order_items i
        ON o.order_id = i.order_id

    WHERE o.order_status = 'delivered'

    GROUP BY
        c.customer_city,
        c.customer_state
)

SELECT
    DENSE_RANK() OVER (
        ORDER BY total_revenue DESC
    ) AS revenue_rank,

    customer_city,
    customer_state,

    ROUND(total_revenue, 2)
        AS total_revenue,

    total_orders,
    total_customers,
    total_items_sold,

    ROUND(
        total_revenue /
        NULLIF(total_orders, 0),
        2
    ) AS average_order_value,

    ROUND(
        total_revenue * 100.0 /
        NULLIF(SUM(total_revenue) OVER (), 0),
        2
    ) AS revenue_contribution_pct

FROM city_sales

ORDER BY
    revenue_rank,
    customer_state,
    customer_city

LIMIT 20;

-- EDA-04.3: Geographical Sales Growth
-- Comparable Period: January to August

WITH state_growth AS (
    SELECT
        c.customer_state,

        SUM(
            CASE
                WHEN YEAR(o.order_purchase_timestamp) = 2017
                THEN i.price
                ELSE 0
            END
        ) AS revenue_2017,

        SUM(
            CASE
                WHEN YEAR(o.order_purchase_timestamp) = 2018
                THEN i.price
                ELSE 0
            END
        ) AS revenue_2018,

        COUNT(DISTINCT
            CASE
                WHEN YEAR(o.order_purchase_timestamp) = 2017
                THEN o.order_id
            END
        ) AS orders_2017,

        COUNT(DISTINCT
            CASE
                WHEN YEAR(o.order_purchase_timestamp) = 2018
                THEN o.order_id
            END
        ) AS orders_2018

    FROM orders o

    INNER JOIN customers c
        ON o.customer_id = c.customer_id

    INNER JOIN order_items i
        ON o.order_id = i.order_id

    WHERE o.order_status = 'delivered'

        AND YEAR(o.order_purchase_timestamp)
            IN (2017, 2018)

        AND MONTH(o.order_purchase_timestamp)
            BETWEEN 1 AND 8

    GROUP BY c.customer_state
)

SELECT
    customer_state,

    ROUND(revenue_2017, 2)
        AS revenue_2017,

    ROUND(revenue_2018, 2)
        AS revenue_2018,

    ROUND(revenue_2018 - revenue_2017, 2)
        AS revenue_change,

    ROUND(
        (revenue_2018 - revenue_2017)
        * 100.0 / NULLIF(revenue_2017, 0),
        2
    ) AS revenue_growth_pct,

    orders_2017,

    orders_2018,

    ROUND(
        (orders_2018 - orders_2017)
        * 100.0 / NULLIF(orders_2017, 0),
        2
    ) AS order_growth_pct,

    CASE
        WHEN revenue_2017 = 0
            AND revenue_2018 > 0
            THEN 'New Sales Activity'

        WHEN revenue_2017 > 0
            AND revenue_2018 = 0
            THEN 'No Sales in 2018'

        WHEN revenue_2018 > revenue_2017
            THEN 'Growing'

        WHEN revenue_2018 < revenue_2017
            THEN 'Declining'

        ELSE 'Stable'

    END AS growth_status

FROM state_growth

ORDER BY revenue_change DESC;

-- =============================================
-- EDA-05: Customer Segmentation
-- =============================================

-- EDA-05.1: Customer Purchase Frequency Segmentation

WITH customer_purchases AS (
    SELECT
        c.customer_unique_id,

        COUNT(DISTINCT o.order_id)
            AS total_orders,

        SUM(i.price)
            AS total_revenue,

        COUNT(*) AS total_items_purchased

    FROM customers c

    INNER JOIN orders o
        ON c.customer_id = o.customer_id

    INNER JOIN order_items i
        ON o.order_id = i.order_id

    WHERE o.order_status = 'delivered'

    GROUP BY c.customer_unique_id
),

customer_segments AS (
    SELECT
        customer_unique_id,
        total_orders,
        total_revenue,
        total_items_purchased,

        CASE
            WHEN total_orders = 1
                THEN 'One-Time Customers'

            WHEN total_orders BETWEEN 2 AND 3
                THEN 'Occasional Repeat Customers'

            WHEN total_orders BETWEEN 4 AND 5
                THEN 'Frequent Customers'

            ELSE 'Highly Frequent Customers'

        END AS customer_segment

    FROM customer_purchases
)

SELECT
    customer_segment,

    COUNT(*) AS total_customers,

    SUM(total_orders) AS total_orders,

    ROUND(SUM(total_revenue), 2)
        AS segment_revenue,

    SUM(total_items_purchased)
        AS total_items_purchased,

    ROUND(AVG(total_orders), 2)
        AS avg_orders_per_customer,

    ROUND(AVG(total_revenue), 2)
        AS avg_revenue_per_customer,

    ROUND(
        COUNT(*) * 100.0 /
        NULLIF(SUM(COUNT(*)) OVER (), 0),
        2
    ) AS customer_contribution_pct,

    ROUND(
        SUM(total_revenue) * 100.0 /
        NULLIF(SUM(SUM(total_revenue)) OVER (), 0),
        2
    ) AS revenue_contribution_pct

FROM customer_segments

GROUP BY customer_segment

ORDER BY avg_orders_per_customer;

-- EDA-05.2: Customer Spending Segmentation

WITH customer_spending AS (
    SELECT
        c.customer_unique_id,

        COUNT(DISTINCT o.order_id)
            AS total_orders,

        SUM(i.price)
            AS total_spending,

        COUNT(*) AS total_items_purchased

    FROM customers c

    INNER JOIN orders o
        ON c.customer_id = o.customer_id

    INNER JOIN order_items i
        ON o.order_id = i.order_id

    WHERE o.order_status = 'delivered'

    GROUP BY c.customer_unique_id
),

customer_segments AS (
    SELECT
        customer_unique_id,
        total_orders,
        total_spending,
        total_items_purchased,

        CASE
            WHEN total_spending < 100
                THEN 'Low-Value Customers'

            WHEN total_spending < 300
                THEN 'Medium-Value Customers'

            WHEN total_spending < 500
                THEN 'High-Value Customers'

            ELSE 'Premium Customers'

        END AS spending_segment

    FROM customer_spending
)

SELECT
    spending_segment,

    COUNT(*) AS total_customers,

    SUM(total_orders) AS total_orders,

    ROUND(SUM(total_spending), 2)
        AS segment_revenue,

    SUM(total_items_purchased)
        AS total_items_purchased,

    ROUND(AVG(total_spending), 2)
        AS avg_spending_per_customer,

    ROUND(AVG(total_orders), 2)
        AS avg_orders_per_customer,

    ROUND(MIN(total_spending), 2)
        AS minimum_customer_spending,

    ROUND(MAX(total_spending), 2)
        AS maximum_customer_spending,

    ROUND(
        COUNT(*) * 100.0 /
        NULLIF(SUM(COUNT(*)) OVER (), 0),
        2
    ) AS customer_contribution_pct,

    ROUND(
        SUM(total_spending) * 100.0 /
        NULLIF(SUM(SUM(total_spending)) OVER (), 0),
        2
    ) AS revenue_contribution_pct

FROM customer_segments

GROUP BY spending_segment

ORDER BY avg_spending_per_customer;

-- EDA-05.3: RFM Customer Segmentation

WITH reference_date AS (
    SELECT
        DATE_ADD(
            DATE(MAX(order_purchase_timestamp)),
            INTERVAL 1 DAY
        ) AS analysis_date

    FROM orders

    WHERE order_status = 'delivered'
),

customer_rfm AS (
    SELECT
        c.customer_unique_id,

        DATEDIFF(
            rd.analysis_date,
            MAX(o.order_purchase_timestamp)
        ) AS recency,

        COUNT(DISTINCT o.order_id)
            AS frequency,

        SUM(i.price) AS monetary

    FROM customers c

    INNER JOIN orders o
        ON c.customer_id = o.customer_id

    INNER JOIN order_items i
        ON o.order_id = i.order_id

    CROSS JOIN reference_date rd

    WHERE o.order_status = 'delivered'

    GROUP BY
        c.customer_unique_id,
        rd.analysis_date
),

rfm_scores AS (
    SELECT
        customer_unique_id,
        recency,
        frequency,
        monetary,

        CASE
            WHEN recency <= 30 THEN 5
            WHEN recency <= 60 THEN 4
            WHEN recency <= 90 THEN 3
            WHEN recency <= 180 THEN 2
            ELSE 1
        END AS r_score,

        CASE
            WHEN frequency >= 5 THEN 5
            WHEN frequency = 4 THEN 4
            WHEN frequency = 3 THEN 3
            WHEN frequency = 2 THEN 2
            ELSE 1
        END AS f_score,

        CASE
            WHEN monetary >= 500 THEN 5
            WHEN monetary >= 300 THEN 4
            WHEN monetary >= 100 THEN 3
            WHEN monetary >= 50 THEN 2
            ELSE 1
        END AS m_score

    FROM customer_rfm
),

rfm_segments AS (
    SELECT
        customer_unique_id,
        recency,
        frequency,
        monetary,
        r_score,
        f_score,
        m_score,

        CONCAT(
            r_score,
            f_score,
            m_score
        ) AS rfm_score,

        CASE
            WHEN r_score >= 4
                AND f_score >= 2
                AND m_score >= 4
                THEN 'Champions'

            WHEN r_score >= 3
                AND f_score >= 2
                THEN 'Loyal Customers'

            WHEN r_score >= 4
                AND f_score = 1
                THEN 'Potential Loyalists'

            WHEN r_score <= 2
                AND m_score >= 4
                THEN 'At-Risk High-Value'

            WHEN r_score = 1
                THEN 'Hibernating Customers'

            ELSE 'Need Attention'

        END AS customer_segment

    FROM rfm_scores
)

SELECT
    customer_segment,

    COUNT(*) AS total_customers,

    ROUND(AVG(recency), 2)
        AS avg_recency_days,

    SUM(frequency) AS total_orders,

    ROUND(AVG(frequency), 2)
        AS avg_purchase_frequency,

    ROUND(SUM(monetary), 2)
        AS segment_revenue,

    ROUND(AVG(monetary), 2)
        AS avg_spending_per_customer,

    ROUND(
        COUNT(*) * 100.0 /
        NULLIF(SUM(COUNT(*)) OVER (), 0),
        2
    ) AS customer_contribution_pct,

    ROUND(
        SUM(monetary) * 100.0 /
        NULLIF(SUM(SUM(monetary)) OVER (), 0),
        2
    ) AS revenue_contribution_pct

FROM rfm_segments

GROUP BY customer_segment

ORDER BY segment_revenue DESC;

-- =============================================
-- EDA-06: Customer Retention Analysis
-- =============================================

-- EDA-06.1: Time Between First and Second Purchases

WITH ranked_orders AS (
    SELECT
        c.customer_unique_id,
        o.order_id,
        o.order_purchase_timestamp,

        ROW_NUMBER() OVER (
            PARTITION BY c.customer_unique_id
            ORDER BY
                o.order_purchase_timestamp,
                o.order_id
        ) AS purchase_number

    FROM customers c

    INNER JOIN orders o
        ON c.customer_id = o.customer_id

    WHERE o.order_status = 'delivered'
),

customer_purchase_dates AS (
    SELECT
        customer_unique_id,

        MAX(
            CASE
                WHEN purchase_number = 1
                THEN order_purchase_timestamp
            END
        ) AS first_purchase,

        MAX(
            CASE
                WHEN purchase_number = 2
                THEN order_purchase_timestamp
            END
        ) AS second_purchase

    FROM ranked_orders

    WHERE purchase_number <= 2

    GROUP BY customer_unique_id
),

repeat_intervals AS (
    SELECT
        customer_unique_id,

        DATEDIFF(
            second_purchase,
            first_purchase
        ) AS days_to_second_purchase

    FROM customer_purchase_dates

    WHERE second_purchase IS NOT NULL
),

repeat_segments AS (
    SELECT
        customer_unique_id,
        days_to_second_purchase,

        CASE
            WHEN days_to_second_purchase = 0
                THEN 'Same-Day Repeat'

            WHEN days_to_second_purchase <= 30
                THEN 'Within 30 Days'

            WHEN days_to_second_purchase <= 60
                THEN 'Within 31-60 Days'

            WHEN days_to_second_purchase <= 90
                THEN 'Within 61-90 Days'

            WHEN days_to_second_purchase <= 180
                THEN 'Within 91-180 Days'

            ELSE 'After 180 Days'

        END AS repeat_purchase_segment

    FROM repeat_intervals
)

SELECT
    repeat_purchase_segment,

    COUNT(*) AS total_repeat_customers,

    ROUND(AVG(days_to_second_purchase), 2)
        AS avg_days_to_second_purchase,

    MIN(days_to_second_purchase)
        AS minimum_days,

    MAX(days_to_second_purchase)
        AS maximum_days,

    ROUND(
        COUNT(*) * 100.0 /
        NULLIF(SUM(COUNT(*)) OVER (), 0),
        2
    ) AS customer_contribution_pct

FROM repeat_segments

GROUP BY repeat_purchase_segment

ORDER BY minimum_days;

-- EDA-06.2: Customer Retention Cohort Analysis

WITH customer_activity AS (
    SELECT DISTINCT
        c.customer_unique_id,

        CAST(
            DATE_FORMAT(
                o.order_purchase_timestamp,
                '%Y-%m-01'
            ) AS DATE
        ) AS activity_month

    FROM customers c

    INNER JOIN orders o
        ON c.customer_id = o.customer_id

    WHERE o.order_status = 'delivered'
),

customer_cohorts AS (
    SELECT
        customer_unique_id,

        MIN(activity_month) AS cohort_month

    FROM customer_activity

    GROUP BY customer_unique_id
),

cohort_sizes AS (
    SELECT
        cohort_month,

        COUNT(*) AS cohort_size

    FROM customer_cohorts

    GROUP BY cohort_month
),

cohort_activity AS (
    SELECT
        cc.cohort_month,

        TIMESTAMPDIFF(
            MONTH,
            cc.cohort_month,
            ca.activity_month
        ) AS month_number,

        COUNT(DISTINCT ca.customer_unique_id)
            AS active_customers

    FROM customer_cohorts cc

    INNER JOIN customer_activity ca
        ON cc.customer_unique_id =
           ca.customer_unique_id

    GROUP BY
        cc.cohort_month,
        month_number
),

month_offsets AS (
    SELECT 0 AS month_number
    UNION ALL SELECT 1
    UNION ALL SELECT 2
    UNION ALL SELECT 3
    UNION ALL SELECT 4
    UNION ALL SELECT 5
    UNION ALL SELECT 6
    UNION ALL SELECT 7
    UNION ALL SELECT 8
    UNION ALL SELECT 9
    UNION ALL SELECT 10
    UNION ALL SELECT 11
    UNION ALL SELECT 12
),

observation_end AS (
    SELECT
        MAX(activity_month) AS last_month

    FROM customer_activity
)

SELECT
    DATE_FORMAT(cs.cohort_month, '%Y-%m')
        AS cohort_month,

    cs.cohort_size,

    mo.month_number,

    COALESCE(ca.active_customers, 0)
        AS active_customers,

    ROUND(
        COALESCE(ca.active_customers, 0)
        * 100.0 /
        NULLIF(cs.cohort_size, 0),
        2
    ) AS retention_rate_pct

FROM cohort_sizes cs

CROSS JOIN month_offsets mo

CROSS JOIN observation_end oe

LEFT JOIN cohort_activity ca
    ON cs.cohort_month = ca.cohort_month
    AND mo.month_number = ca.month_number

WHERE DATE_ADD(
    cs.cohort_month,
    INTERVAL mo.month_number MONTH
) <= oe.last_month

ORDER BY
    cs.cohort_month,
    mo.month_number;
    
    -- EDA-06.3: 30-Day, 60-Day and 90-Day
-- Repeat Purchase Rates

WITH observation_end AS (
    SELECT
        MAX(DATE(order_purchase_timestamp))
            AS analysis_end_date

    FROM orders

    WHERE order_status = 'delivered'
),

ranked_orders AS (
    SELECT
        c.customer_unique_id,
        o.order_id,
        o.order_purchase_timestamp,

        ROW_NUMBER() OVER (
            PARTITION BY c.customer_unique_id
            ORDER BY
                o.order_purchase_timestamp,
                o.order_id
        ) AS purchase_number

    FROM customers c

    INNER JOIN orders o
        ON c.customer_id = o.customer_id

    WHERE o.order_status = 'delivered'
),

customer_purchases AS (
    SELECT
        customer_unique_id,

        MAX(
            CASE
                WHEN purchase_number = 1
                THEN order_purchase_timestamp
            END
        ) AS first_purchase,

        MAX(
            CASE
                WHEN purchase_number = 2
                THEN order_purchase_timestamp
            END
        ) AS second_purchase

    FROM ranked_orders

    WHERE purchase_number <= 2

    GROUP BY customer_unique_id
),

customer_followup AS (
    SELECT
        cp.customer_unique_id,

        DATEDIFF(
            oe.analysis_end_date,
            cp.first_purchase
        ) AS observation_days,

        DATEDIFF(
            cp.second_purchase,
            cp.first_purchase
        ) AS days_to_second_purchase

    FROM customer_purchases cp

    CROSS JOIN observation_end oe
),

retention_windows AS (
    SELECT 30 AS retention_days
    UNION ALL
    SELECT 60
    UNION ALL
    SELECT 90
),

retention_summary AS (
    SELECT
        rw.retention_days,

        COUNT(*) AS eligible_customers,

        SUM(
            CASE
                WHEN cf.days_to_second_purchase
                    BETWEEN 0 AND rw.retention_days
                THEN 1
                ELSE 0
            END
        ) AS repeat_customers,

        SUM(
            CASE
                WHEN cf.days_to_second_purchase = 0
                THEN 1
                ELSE 0
            END
        ) AS same_day_repeat_customers

    FROM customer_followup cf

    CROSS JOIN retention_windows rw

    WHERE cf.observation_days >= rw.retention_days

    GROUP BY rw.retention_days
)

SELECT
    retention_days,

    eligible_customers,

    repeat_customers,

    eligible_customers - repeat_customers
        AS non_repeat_customers_within_window,

    same_day_repeat_customers,

    ROUND(
        repeat_customers * 100.0 /
        NULLIF(eligible_customers, 0),
        2
    ) AS repeat_purchase_rate_pct,

    ROUND(
        (repeat_customers - same_day_repeat_customers)
        * 100.0 /
        NULLIF(eligible_customers, 0),
        2
    ) AS later_day_second_purchase_rate_pct

FROM retention_summary

ORDER BY retention_days;

-- =============================================
-- EDA-07: Seller Performance Analysis
-- =============================================

-- EDA-07.1: Top 10 Sellers by Revenue

WITH seller_sales AS (
    SELECT
        s.seller_id,
        s.seller_city,
        s.seller_state,

        SUM(i.price) AS total_revenue,

        COUNT(DISTINCT o.order_id)
            AS total_orders,

        COUNT(*) AS total_items_sold,

        COUNT(DISTINCT i.product_id)
            AS unique_products_sold,

        COUNT(DISTINCT c.customer_unique_id)
            AS total_customers

    FROM sellers s

    INNER JOIN order_items i
        ON s.seller_id = i.seller_id

    INNER JOIN orders o
        ON i.order_id = o.order_id

    INNER JOIN customers c
        ON o.customer_id = c.customer_id

    WHERE o.order_status = 'delivered'

    GROUP BY
        s.seller_id,
        s.seller_city,
        s.seller_state
)

SELECT
    DENSE_RANK() OVER (
        ORDER BY total_revenue DESC
    ) AS seller_rank,

    seller_id,
    seller_city,
    seller_state,

    ROUND(total_revenue, 2)
        AS total_revenue,

    total_orders,
    total_items_sold,
    unique_products_sold,
    total_customers,

    ROUND(
        total_revenue /
        NULLIF(total_orders, 0),
        2
    ) AS revenue_per_seller_order,

    ROUND(
        total_revenue /
        NULLIF(total_items_sold, 0),
        2
    ) AS average_selling_price,

    ROUND(
        total_revenue * 100.0 /
        NULLIF(SUM(total_revenue) OVER (), 0),
        2
    ) AS revenue_contribution_pct

FROM seller_sales

ORDER BY
    total_revenue DESC,
    seller_id

LIMIT 10;

-- EDA-07.2: Seller Sales Performance Segmentation

WITH seller_sales AS (
    SELECT
        i.seller_id,

        SUM(i.price) AS total_revenue,

        COUNT(*) AS total_items_sold,

        COUNT(DISTINCT o.order_id)
            AS total_orders

    FROM order_items i

    INNER JOIN orders o
        ON i.order_id = o.order_id

    WHERE o.order_status = 'delivered'

    GROUP BY i.seller_id
),

seller_benchmarks AS (
    SELECT
        AVG(total_revenue)
            AS average_seller_revenue,

        AVG(total_items_sold)
            AS average_seller_volume

    FROM seller_sales
),

seller_segments AS (
    SELECT
        s.seller_id,

        COALESCE(ss.total_revenue, 0)
            AS total_revenue,

        COALESCE(ss.total_items_sold, 0)
            AS total_items_sold,

        COALESCE(ss.total_orders, 0)
            AS total_orders,

        CASE
            WHEN ss.seller_id IS NULL
                THEN 'No Delivered Sales'

            WHEN ss.total_revenue >=
                 sb.average_seller_revenue
                AND ss.total_items_sold >=
                    sb.average_seller_volume
                THEN 'Star Sellers'

            WHEN ss.total_revenue >=
                 sb.average_seller_revenue
                AND ss.total_items_sold <
                    sb.average_seller_volume
                THEN 'Revenue Leaders'

            WHEN ss.total_revenue <
                 sb.average_seller_revenue
                AND ss.total_items_sold >=
                    sb.average_seller_volume
                THEN 'Volume Drivers'

            ELSE 'Low Performers'

        END AS seller_segment

    FROM sellers s

    LEFT JOIN seller_sales ss
        ON s.seller_id = ss.seller_id

    CROSS JOIN seller_benchmarks sb
)

SELECT
    seller_segment,

    COUNT(*) AS total_sellers,

    ROUND(SUM(total_revenue), 2)
        AS segment_revenue,

    SUM(total_items_sold)
        AS total_items_sold,

    SUM(total_orders)
        AS seller_order_count,

    ROUND(AVG(total_revenue), 2)
        AS avg_revenue_per_seller,

    ROUND(AVG(total_items_sold), 2)
        AS avg_items_per_seller,

    ROUND(
        COUNT(*) * 100.0 /
        NULLIF(SUM(COUNT(*)) OVER (), 0),
        2
    ) AS seller_contribution_pct,

    ROUND(
        SUM(total_revenue) * 100.0 /
        NULLIF(SUM(SUM(total_revenue)) OVER (), 0),
        2
    ) AS revenue_contribution_pct

FROM seller_segments

GROUP BY seller_segment

ORDER BY segment_revenue DESC;

-- EDA-07.3: Seller Operational Performance

WITH seller_orders AS (
    SELECT DISTINCT
        seller_id,
        order_id
    FROM order_items
),

order_review_summary AS (
    SELECT
        order_id,

        AVG(review_score) AS avg_review_score,

        AVG(
            CASE
                WHEN review_score <= 2 THEN 1.0
                ELSE 0.0
            END
        ) AS negative_review_ratio

    FROM order_reviews

    WHERE review_score BETWEEN 1 AND 5

    GROUP BY order_id
),

seller_metrics AS (
    SELECT
        s.seller_id,
        s.seller_city,
        s.seller_state,

        COUNT(*) AS total_orders,

        SUM(
            CASE
                WHEN o.order_status = 'delivered'
                THEN 1 ELSE 0
            END
        ) AS delivered_orders,

        SUM(
            CASE
                WHEN o.order_status = 'canceled'
                THEN 1 ELSE 0
            END
        ) AS cancelled_orders,

        SUM(
            CASE
                WHEN o.order_status = 'delivered'
                AND o.order_purchase_timestamp IS NOT NULL
                AND o.order_delivered_customer_date IS NOT NULL
                AND o.order_delivered_customer_date >=
                    o.order_purchase_timestamp
                THEN 1 ELSE 0
            END
        ) AS valid_delivery_orders,

        AVG(
            CASE
                WHEN o.order_status = 'delivered'
                AND o.order_delivered_customer_date >=
                    o.order_purchase_timestamp
                THEN TIMESTAMPDIFF(
                    SECOND,
                    o.order_purchase_timestamp,
                    o.order_delivered_customer_date
                ) / 86400.0
            END
        ) AS avg_delivery_days,

        SUM(
            CASE
                WHEN o.order_status = 'delivered'
                AND o.order_delivered_customer_date >=
                    o.order_purchase_timestamp
                AND o.order_estimated_delivery_date
                    IS NOT NULL
                THEN 1 ELSE 0
            END
        ) AS valid_late_delivery_orders,

        SUM(
            CASE
                WHEN o.order_status = 'delivered'
                AND o.order_delivered_customer_date >=
                    o.order_purchase_timestamp
                AND DATE(o.order_delivered_customer_date) >
                    DATE(o.order_estimated_delivery_date)
                THEN 1 ELSE 0
            END
        ) AS late_orders,

        COUNT(r.order_id) AS reviewed_orders,

        AVG(r.avg_review_score)
            AS avg_review_score,

        AVG(r.negative_review_ratio)
            AS negative_review_ratio

    FROM seller_orders so

    INNER JOIN sellers s
        ON so.seller_id = s.seller_id

    INNER JOIN orders o
        ON so.order_id = o.order_id

    LEFT JOIN order_review_summary r
        ON o.order_id = r.order_id

    GROUP BY
        s.seller_id,
        s.seller_city,
        s.seller_state
)

SELECT
    seller_id,
    seller_city,
    seller_state,
    total_orders,
    delivered_orders,
    cancelled_orders,

    ROUND(
        delivered_orders * 100.0 /
        NULLIF(total_orders, 0),
        2
    ) AS delivery_success_rate_pct,

    ROUND(
        cancelled_orders * 100.0 /
        NULLIF(total_orders, 0),
        2
    ) AS cancellation_rate_pct,

    valid_delivery_orders,

    ROUND(avg_delivery_days, 2)
        AS avg_delivery_days,

    valid_late_delivery_orders,
    late_orders,

    ROUND(
        late_orders * 100.0 /
        NULLIF(valid_late_delivery_orders, 0),
        2
    ) AS late_delivery_rate_pct,

    reviewed_orders,

    ROUND(avg_review_score, 2)
        AS avg_review_score,

    ROUND(negative_review_ratio * 100, 2)
        AS negative_review_rate_pct

FROM seller_metrics

WHERE total_orders >= 50

ORDER BY
    total_orders DESC,
    seller_id

LIMIT 20;

-- =============================================
-- EDA-08: Payment Analysis
-- =============================================

-- EDA-08.1: Payment Method Performance

WITH payment_summary AS (
    SELECT
        p.payment_type,

        COUNT(*) AS total_payment_records,

        COUNT(DISTINCT p.order_id)
            AS total_orders,

        COUNT(DISTINCT c.customer_unique_id)
            AS total_customers,

        SUM(p.payment_value)
            AS total_payment_value,

        AVG(p.payment_value)
            AS avg_payment_value,

        MIN(p.payment_value)
            AS minimum_payment_value,

        MAX(p.payment_value)
            AS maximum_payment_value

    FROM order_payments p

    INNER JOIN orders o
        ON p.order_id = o.order_id

    INNER JOIN customers c
        ON o.customer_id = c.customer_id

    WHERE o.order_status = 'delivered'

    GROUP BY p.payment_type
)

SELECT
    DENSE_RANK() OVER (
        ORDER BY total_payment_value DESC
    ) AS payment_rank,

    payment_type,
    total_payment_records,
    total_orders,
    total_customers,

    ROUND(total_payment_value, 2)
        AS total_payment_value,

    ROUND(avg_payment_value, 2)
        AS avg_payment_value,

    ROUND(minimum_payment_value, 2)
        AS minimum_payment_value,

    ROUND(maximum_payment_value, 2)
        AS maximum_payment_value,

    ROUND(
        total_payment_records * 100.0 /
        NULLIF(
            SUM(total_payment_records) OVER (),
            0
        ),
        2
    ) AS payment_record_contribution_pct,

    ROUND(
        total_payment_value * 100.0 /
        NULLIF(
            SUM(total_payment_value) OVER (),
            0
        ),
        2
    ) AS payment_value_contribution_pct

FROM payment_summary

ORDER BY
    total_payment_value DESC,
    payment_type;
    
    -- EDA-08.2: Payment Installment Analysis

WITH installment_payments AS (
    SELECT
        p.order_id,
        c.customer_unique_id,
        p.payment_installments,
        p.payment_value,

        CASE
            WHEN p.payment_installments = 0
                THEN 'Zero Installments'

            WHEN p.payment_installments = 1
                THEN 'Single Payment'

            WHEN p.payment_installments BETWEEN 2 AND 3
                THEN 'Short-Term Installments'

            WHEN p.payment_installments BETWEEN 4 AND 6
                THEN 'Medium-Term Installments'

            WHEN p.payment_installments BETWEEN 7 AND 12
                THEN 'Long-Term Installments'

            WHEN p.payment_installments >= 13
                THEN 'Extended Installments'

            ELSE 'Unknown or Invalid'

        END AS installment_segment

    FROM order_payments p

    INNER JOIN orders o
        ON p.order_id = o.order_id

    INNER JOIN customers c
        ON o.customer_id = c.customer_id

    WHERE o.order_status = 'delivered'
        AND p.payment_type = 'credit_card'
),

installment_summary AS (
    SELECT
        installment_segment,

        COUNT(*) AS total_payment_records,

        COUNT(DISTINCT order_id)
            AS total_orders,

        COUNT(DISTINCT customer_unique_id)
            AS total_customers,

        SUM(payment_value)
            AS total_payment_value,

        AVG(payment_value)
            AS avg_payment_value,

        AVG(payment_installments)
            AS avg_installments,

        MIN(payment_installments)
            AS minimum_installments,

        MAX(payment_installments)
            AS maximum_installments

    FROM installment_payments

    GROUP BY installment_segment
)

SELECT
    installment_segment,
    total_payment_records,
    total_orders,
    total_customers,

    ROUND(total_payment_value, 2)
        AS total_payment_value,

    ROUND(avg_payment_value, 2)
        AS avg_payment_value,

    ROUND(avg_installments, 2)
        AS avg_installments,

    minimum_installments,
    maximum_installments,

    ROUND(
        total_payment_records * 100.0 /
        NULLIF(
            SUM(total_payment_records) OVER (),
            0
        ),
        2
    ) AS payment_record_contribution_pct,

    ROUND(
        total_payment_value * 100.0 /
        NULLIF(
            SUM(total_payment_value) OVER (),
            0
        ),
        2
    ) AS payment_value_contribution_pct

FROM installment_summary

ORDER BY
    minimum_installments,
    installment_segment;
    
    -- EDA-08.3: Multiple Payment Methods
-- and Order Payment Behaviour

WITH order_payment_summary AS (
    SELECT
        order_id,

        COUNT(*) AS payment_record_count,

        COUNT(DISTINCT payment_type)
            AS payment_method_count,

        SUM(payment_value)
            AS total_payment_value

    FROM order_payments

    GROUP BY order_id
),

order_item_summary AS (
    SELECT
        order_id,

        SUM(price) AS merchandise_revenue,

        SUM(freight_value) AS freight_value

    FROM order_items

    GROUP BY order_id
),

payment_behaviour AS (
    SELECT
        o.order_id,
        c.customer_unique_id,

        COALESCE(p.payment_record_count, 0)
            AS payment_record_count,

        COALESCE(p.payment_method_count, 0)
            AS payment_method_count,

        p.total_payment_value,

        i.merchandise_revenue,
        i.freight_value,

        CASE
            WHEN p.order_id IS NULL
                THEN 'No Payment Record'

            WHEN p.payment_record_count = 1
                THEN 'Single Payment Record'

            WHEN p.payment_method_count = 1
                THEN 'Multiple Records - Same Method'

            ELSE 'Multiple Payment Methods'

        END AS payment_segment

    FROM orders o

    INNER JOIN customers c
        ON o.customer_id = c.customer_id

    LEFT JOIN order_payment_summary p
        ON o.order_id = p.order_id

    LEFT JOIN order_item_summary i
        ON o.order_id = i.order_id

    WHERE o.order_status = 'delivered'
)

SELECT
    payment_segment,

    COUNT(*) AS total_orders,

    COUNT(DISTINCT customer_unique_id)
        AS total_customers,

    SUM(payment_record_count)
        AS total_payment_records,

    ROUND(AVG(payment_record_count), 2)
        AS avg_payment_records_per_order,

    ROUND(AVG(payment_method_count), 2)
        AS avg_payment_methods_per_order,

    ROUND(SUM(total_payment_value), 2)
        AS total_payment_value,

    ROUND(AVG(total_payment_value), 2)
        AS avg_order_payment_value,

    ROUND(SUM(merchandise_revenue), 2)
        AS merchandise_revenue,

    ROUND(SUM(freight_value), 2)
        AS total_freight_value,

    ROUND(
        SUM(merchandise_revenue + freight_value),
        2
    ) AS expected_order_value,

    ROUND(
        SUM(
            total_payment_value -
            (merchandise_revenue + freight_value)
        ),
        2
    ) AS net_payment_difference,

    SUM(
        CASE
            WHEN total_payment_value IS NOT NULL
            AND merchandise_revenue IS NOT NULL
            AND freight_value IS NOT NULL
            AND ABS(
                total_payment_value -
                (merchandise_revenue + freight_value)
            ) > 0.01
            THEN 1 ELSE 0
        END
    ) AS mismatched_payment_orders,

    ROUND(
        COUNT(*) * 100.0 /
        NULLIF(SUM(COUNT(*)) OVER (), 0),
        2
    ) AS order_contribution_pct,

    ROUND(
        SUM(total_payment_value) * 100.0 /
        NULLIF(
            SUM(SUM(total_payment_value)) OVER (),
            0
        ),
        2
    ) AS payment_value_contribution_pct

FROM payment_behaviour

GROUP BY payment_segment

ORDER BY total_orders DESC;

-- EDA-08.4: Payment Reconciliation
-- Additional Data Quality Validation

WITH order_payment_summary AS (
    SELECT
        order_id,
        SUM(payment_value) AS total_payment_value

    FROM order_payments

    GROUP BY order_id
),

order_item_summary AS (
    SELECT
        order_id,
        SUM(price) AS merchandise_revenue,
        SUM(freight_value) AS freight_value

    FROM order_items

    GROUP BY order_id
),

payment_reconciliation AS (
    SELECT
        o.order_id,

        p.total_payment_value,

        i.merchandise_revenue,
        i.freight_value,

        i.merchandise_revenue + i.freight_value
            AS expected_order_value,

        ROUND(
            p.total_payment_value -
            (i.merchandise_revenue + i.freight_value),
            2
        ) AS payment_difference

    FROM orders o

    LEFT JOIN order_payment_summary p
        ON o.order_id = p.order_id

    LEFT JOIN order_item_summary i
        ON o.order_id = i.order_id

    WHERE o.order_status = 'delivered'
),

reconciliation_status AS (
    SELECT
        *,

        CASE
            WHEN total_payment_value IS NULL
                THEN 'Missing Payment Record'

            WHEN expected_order_value IS NULL
                THEN 'Missing Order Value'

            WHEN ABS(payment_difference) <= 0.01
                THEN 'Reconciled'

            WHEN payment_difference > 0.01
                THEN 'Payment Above Expected Value'

            WHEN payment_difference < -0.01
                THEN 'Payment Below Expected Value'

            ELSE 'Unknown'

        END AS reconciliation_category

    FROM payment_reconciliation
)

SELECT
    reconciliation_category,

    COUNT(*) AS total_orders,

    ROUND(SUM(expected_order_value), 2)
        AS expected_order_value,

    ROUND(SUM(total_payment_value), 2)
        AS recorded_payment_value,

    ROUND(SUM(payment_difference), 2)
        AS net_payment_difference,

    ROUND(SUM(ABS(payment_difference)), 2)
        AS absolute_payment_difference,

    ROUND(AVG(ABS(payment_difference)), 2)
        AS avg_absolute_difference,

    ROUND(MAX(ABS(payment_difference)), 2)
        AS max_absolute_difference,

    ROUND(
        COUNT(*) * 100.0 /
        NULLIF(SUM(COUNT(*)) OVER (), 0),
        4
    ) AS order_contribution_pct

FROM reconciliation_status

GROUP BY reconciliation_category

ORDER BY total_orders DESC; 

-- =============================================
-- EDA-09: Delivery Performance Analysis
-- =============================================

-- EDA-09.1: Monthly Delivery Performance

WITH delivery_data AS (
    SELECT
        order_id,

        DATE_FORMAT(
            order_purchase_timestamp,
            '%Y-%m'
        ) AS purchase_month,

        CASE
            WHEN order_purchase_timestamp IS NOT NULL
                AND order_delivered_customer_date IS NOT NULL
                AND order_delivered_customer_date >=
                    order_purchase_timestamp
            THEN 1 ELSE 0
        END AS valid_delivery,

        CASE
            WHEN order_purchase_timestamp IS NOT NULL
                AND order_delivered_customer_date IS NOT NULL
                AND order_estimated_delivery_date IS NOT NULL
                AND order_delivered_customer_date >=
                    order_purchase_timestamp
            THEN 1 ELSE 0
        END AS valid_delivery_comparison,

        TIMESTAMPDIFF(
            SECOND,
            order_purchase_timestamp,
            order_delivered_customer_date
        ) / 86400.0 AS actual_delivery_days,

        TIMESTAMPDIFF(
            SECOND,
            order_purchase_timestamp,
            order_estimated_delivery_date
        ) / 86400.0 AS estimated_delivery_days,

        DATEDIFF(
            order_delivered_customer_date,
            order_estimated_delivery_date
        ) AS delivery_difference_days

    FROM orders

    WHERE order_status = 'delivered'
),

monthly_delivery AS (
    SELECT
        purchase_month,

        COUNT(*) AS total_delivered_orders,

        SUM(valid_delivery)
            AS valid_delivery_orders,

        SUM(valid_delivery_comparison)
            AS valid_comparison_orders,

        AVG(
            CASE
                WHEN valid_delivery = 1
                THEN actual_delivery_days
            END
        ) AS avg_delivery_days,

        AVG(
            CASE
                WHEN valid_delivery_comparison = 1
                THEN estimated_delivery_days
            END
        ) AS avg_estimated_delivery_days,

        SUM(
            CASE
                WHEN valid_delivery_comparison = 1
                    AND delivery_difference_days < 0
                THEN 1 ELSE 0
            END
        ) AS early_orders,

        SUM(
            CASE
                WHEN valid_delivery_comparison = 1
                    AND delivery_difference_days = 0
                THEN 1 ELSE 0
            END
        ) AS on_time_orders,

        SUM(
            CASE
                WHEN valid_delivery_comparison = 1
                    AND delivery_difference_days > 0
                THEN 1 ELSE 0
            END
        ) AS late_orders,

        AVG(
            CASE
                WHEN valid_delivery_comparison = 1
                    AND delivery_difference_days > 0
                THEN delivery_difference_days
            END
        ) AS avg_late_days

    FROM delivery_data

    GROUP BY purchase_month
)

SELECT
    purchase_month,
    total_delivered_orders,
    valid_delivery_orders,

    total_delivered_orders - valid_delivery_orders
        AS excluded_delivery_orders,

    valid_comparison_orders,

    ROUND(avg_delivery_days, 2)
        AS avg_delivery_days,

    ROUND(avg_estimated_delivery_days, 2)
        AS avg_estimated_delivery_days,

    early_orders,
    on_time_orders,
    late_orders,

    ROUND(
        (early_orders + on_time_orders) * 100.0 /
        NULLIF(valid_comparison_orders, 0),
        2
    ) AS on_time_delivery_rate_pct,

    ROUND(
        late_orders * 100.0 /
        NULLIF(valid_comparison_orders, 0),
        2
    ) AS late_delivery_rate_pct,

    ROUND(avg_late_days, 2)
        AS avg_late_days

FROM monthly_delivery

ORDER BY purchase_month;

-- EDA-09.2: State-wise Delivery Performance

WITH order_freight AS (
    SELECT
        order_id,
        SUM(freight_value) AS total_freight
    FROM order_items
    GROUP BY order_id
),

delivery_data AS (
    SELECT
        o.order_id,
        c.customer_state,
        f.total_freight,

        CASE
            WHEN o.order_purchase_timestamp IS NOT NULL
                AND o.order_delivered_customer_date IS NOT NULL
                AND o.order_delivered_customer_date >=
                    o.order_purchase_timestamp
            THEN 1 ELSE 0
        END AS valid_delivery,

        CASE
            WHEN o.order_purchase_timestamp IS NOT NULL
                AND o.order_delivered_customer_date IS NOT NULL
                AND o.order_estimated_delivery_date IS NOT NULL
                AND o.order_delivered_customer_date >=
                    o.order_purchase_timestamp
            THEN 1 ELSE 0
        END AS valid_comparison,

        TIMESTAMPDIFF(
            SECOND,
            o.order_purchase_timestamp,
            o.order_delivered_customer_date
        ) / 86400.0 AS actual_delivery_days,

        TIMESTAMPDIFF(
            SECOND,
            o.order_purchase_timestamp,
            o.order_estimated_delivery_date
        ) / 86400.0 AS estimated_delivery_days,

        DATEDIFF(
            o.order_delivered_customer_date,
            o.order_estimated_delivery_date
        ) AS delivery_difference_days

    FROM orders o

    INNER JOIN customers c
        ON o.customer_id = c.customer_id

    LEFT JOIN order_freight f
        ON o.order_id = f.order_id

    WHERE o.order_status = 'delivered'
),

state_delivery AS (
    SELECT
        customer_state,

        COUNT(*) AS total_delivered_orders,

        SUM(valid_delivery)
            AS valid_delivery_orders,

        SUM(valid_comparison)
            AS valid_comparison_orders,

        AVG(
            CASE
                WHEN valid_delivery = 1
                THEN actual_delivery_days
            END
        ) AS avg_delivery_days,

        AVG(
            CASE
                WHEN valid_comparison = 1
                THEN estimated_delivery_days
            END
        ) AS avg_estimated_delivery_days,

        SUM(total_freight)
            AS total_freight_value,

        AVG(total_freight)
            AS avg_freight_per_order,

        SUM(
            CASE
                WHEN valid_comparison = 1
                    AND delivery_difference_days < 0
                THEN 1 ELSE 0
            END
        ) AS early_orders,

        SUM(
            CASE
                WHEN valid_comparison = 1
                    AND delivery_difference_days = 0
                THEN 1 ELSE 0
            END
        ) AS on_time_orders,

        SUM(
            CASE
                WHEN valid_comparison = 1
                    AND delivery_difference_days > 0
                THEN 1 ELSE 0
            END
        ) AS late_orders,

        AVG(
            CASE
                WHEN valid_comparison = 1
                    AND delivery_difference_days > 0
                THEN delivery_difference_days
            END
        ) AS avg_late_days

    FROM delivery_data

    GROUP BY customer_state
)

SELECT
    customer_state,
    total_delivered_orders,
    valid_delivery_orders,

    total_delivered_orders - valid_delivery_orders
        AS excluded_delivery_orders,

    valid_comparison_orders,

    ROUND(avg_delivery_days, 2)
        AS avg_delivery_days,

    ROUND(avg_estimated_delivery_days, 2)
        AS avg_estimated_delivery_days,

    ROUND(total_freight_value, 2)
        AS total_freight_value,

    ROUND(avg_freight_per_order, 2)
        AS avg_freight_per_order,

    early_orders,
    on_time_orders,
    late_orders,

    ROUND(
        (early_orders + on_time_orders) * 100.0 /
        NULLIF(valid_comparison_orders, 0),
        2
    ) AS on_time_delivery_rate_pct,

    ROUND(
        late_orders * 100.0 /
        NULLIF(valid_comparison_orders, 0),
        2
    ) AS late_delivery_rate_pct,

    ROUND(avg_late_days, 2)
        AS avg_late_days,

    ROUND(
        late_orders * 100.0 /
        NULLIF(SUM(late_orders) OVER (), 0),
        2
    ) AS late_order_contribution_pct

FROM state_delivery

ORDER BY
    late_delivery_rate_pct DESC,
    customer_state;
    
    -- EDA-09.3: Order Fulfilment and Delivery Stage Analysis

WITH fulfilment_data AS (
    SELECT
        order_id,

        CASE
            WHEN order_purchase_timestamp IS NULL
                OR order_approved_at IS NULL
                OR order_delivered_carrier_date IS NULL
                OR order_delivered_customer_date IS NULL
            THEN 'Missing Stage Timestamp'

            WHEN order_approved_at <
                    order_purchase_timestamp

                OR order_delivered_carrier_date <
                    order_approved_at

                OR order_delivered_customer_date <
                    order_delivered_carrier_date
            THEN 'Invalid Stage Sequence'

            WHEN order_estimated_delivery_date IS NULL
            THEN 'Missing Estimated Date'

            WHEN DATE(order_delivered_customer_date) <
                    DATE(order_estimated_delivery_date)
            THEN 'Early Delivery'

            WHEN DATE(order_delivered_customer_date) =
                    DATE(order_estimated_delivery_date)
            THEN 'On-Time Delivery'

            ELSE 'Late Delivery'

        END AS delivery_segment,

        TIMESTAMPDIFF(
            SECOND,
            order_purchase_timestamp,
            order_approved_at
        ) / 86400.0 AS approval_days,

        TIMESTAMPDIFF(
            SECOND,
            order_approved_at,
            order_delivered_carrier_date
        ) / 86400.0 AS fulfilment_days,

        TIMESTAMPDIFF(
            SECOND,
            order_delivered_carrier_date,
            order_delivered_customer_date
        ) / 86400.0 AS transit_days,

        TIMESTAMPDIFF(
            SECOND,
            order_purchase_timestamp,
            order_delivered_customer_date
        ) / 86400.0 AS total_delivery_days

    FROM orders

    WHERE order_status = 'delivered'
),

stage_summary AS (
    SELECT
        delivery_segment,

        COUNT(*) AS total_orders,

        AVG(
            CASE
                WHEN delivery_segment IN (
                    'Early Delivery',
                    'On-Time Delivery',
                    'Late Delivery'
                )
                THEN approval_days
            END
        ) AS avg_approval_days,

        AVG(
            CASE
                WHEN delivery_segment IN (
                    'Early Delivery',
                    'On-Time Delivery',
                    'Late Delivery'
                )
                THEN fulfilment_days
            END
        ) AS avg_fulfilment_days,

        AVG(
            CASE
                WHEN delivery_segment IN (
                    'Early Delivery',
                    'On-Time Delivery',
                    'Late Delivery'
                )
                THEN transit_days
            END
        ) AS avg_transit_days,

        AVG(
            CASE
                WHEN delivery_segment IN (
                    'Early Delivery',
                    'On-Time Delivery',
                    'Late Delivery'
                )
                THEN total_delivery_days
            END
        ) AS avg_total_delivery_days

    FROM fulfilment_data

    GROUP BY delivery_segment
)

SELECT
    delivery_segment,
    total_orders,

    ROUND(avg_approval_days, 2)
        AS avg_approval_days,

    ROUND(avg_fulfilment_days, 2)
        AS avg_fulfilment_days,

    ROUND(avg_transit_days, 2)
        AS avg_transit_days,

    ROUND(avg_total_delivery_days, 2)
        AS avg_total_delivery_days,

    ROUND(
        avg_approval_days * 100.0 /
        NULLIF(avg_total_delivery_days, 0),
        2
    ) AS approval_time_contribution_pct,

    ROUND(
        avg_fulfilment_days * 100.0 /
        NULLIF(avg_total_delivery_days, 0),
        2
    ) AS fulfilment_time_contribution_pct,

    ROUND(
        avg_transit_days * 100.0 /
        NULLIF(avg_total_delivery_days, 0),
        2
    ) AS transit_time_contribution_pct,

    ROUND(
        total_orders * 100.0 /
        NULLIF(SUM(total_orders) OVER (), 0),
        2
    ) AS order_contribution_pct

FROM stage_summary

ORDER BY
    CASE delivery_segment
        WHEN 'Early Delivery' THEN 1
        WHEN 'On-Time Delivery' THEN 2
        WHEN 'Late Delivery' THEN 3
        WHEN 'Missing Stage Timestamp' THEN 4
        WHEN 'Invalid Stage Sequence' THEN 5
        ELSE 6
    END;
    
    -- EDA-09.4: Fulfilment Timestamp Validation
-- Additional Data Quality Investigation

WITH timestamp_validation AS (
    SELECT
        order_id,

        CASE
            WHEN order_purchase_timestamp IS NULL
            THEN 1 ELSE 0
        END AS missing_purchase,

        CASE
            WHEN order_approved_at IS NULL
            THEN 1 ELSE 0
        END AS missing_approval,

        CASE
            WHEN order_delivered_carrier_date IS NULL
            THEN 1 ELSE 0
        END AS missing_carrier,

        CASE
            WHEN order_delivered_customer_date IS NULL
            THEN 1 ELSE 0
        END AS missing_delivery,

        CASE
            WHEN order_approved_at <
                order_purchase_timestamp
            THEN 1 ELSE 0
        END AS invalid_approval_sequence,

        CASE
            WHEN order_delivered_carrier_date <
                order_approved_at
            THEN 1 ELSE 0
        END AS invalid_fulfilment_sequence,

        CASE
            WHEN order_delivered_customer_date <
                order_delivered_carrier_date
            THEN 1 ELSE 0
        END AS invalid_transit_sequence

    FROM orders

    WHERE order_status = 'delivered'
),

validation_summary AS (
    SELECT
        *,

        missing_purchase +
        missing_approval +
        missing_carrier +
        missing_delivery
            AS missing_timestamp_count,

        invalid_approval_sequence +
        invalid_fulfilment_sequence +
        invalid_transit_sequence
            AS invalid_sequence_count

    FROM timestamp_validation
)

SELECT
    COUNT(*) AS total_delivered_orders,

    SUM(missing_purchase)
        AS missing_purchase_timestamps,

    SUM(missing_approval)
        AS missing_approval_timestamps,

    SUM(missing_carrier)
        AS missing_carrier_timestamps,

    SUM(missing_delivery)
        AS missing_delivery_timestamps,

    SUM(
        CASE
            WHEN missing_timestamp_count > 0
            THEN 1 ELSE 0
        END
    ) AS orders_with_missing_timestamps,

    SUM(
        CASE
            WHEN missing_timestamp_count = 0
            THEN invalid_approval_sequence
            ELSE 0
        END
    ) AS approval_before_purchase,

    SUM(
        CASE
            WHEN missing_timestamp_count = 0
            THEN invalid_fulfilment_sequence
            ELSE 0
        END
    ) AS carrier_before_approval,

    SUM(
        CASE
            WHEN missing_timestamp_count = 0
            THEN invalid_transit_sequence
            ELSE 0
        END
    ) AS delivery_before_carrier,

    SUM(
        CASE
            WHEN missing_timestamp_count = 0
                AND invalid_sequence_count > 0
            THEN 1 ELSE 0
        END
    ) AS orders_with_invalid_sequences,

    SUM(
        CASE
            WHEN missing_timestamp_count = 0
                AND invalid_sequence_count > 1
            THEN 1 ELSE 0
        END
    ) AS orders_with_multiple_invalid_sequences,

    SUM(
        CASE
            WHEN missing_timestamp_count = 0
                AND invalid_sequence_count = 0
            THEN 1 ELSE 0
        END
    ) AS valid_fulfilment_orders

FROM validation_summary;

-- =============================================
-- EDA-10: Customer Satisfaction Analysis
-- =============================================

-- EDA-10.1: Customer Review Score Distribution

WITH review_summary AS (
    SELECT
        r.review_score,

        CASE
            WHEN r.review_score = 5
                THEN 'Very Satisfied'
            WHEN r.review_score = 4
                THEN 'Satisfied'
            WHEN r.review_score = 3
                THEN 'Neutral'
            WHEN r.review_score = 2
                THEN 'Dissatisfied'
            WHEN r.review_score = 1
                THEN 'Very Dissatisfied'
        END AS satisfaction_level,

        CASE
            WHEN r.review_score >= 4
                THEN 'Positive'
            WHEN r.review_score = 3
                THEN 'Neutral'
            ELSE 'Negative'
        END AS sentiment_category,

        COUNT(*) AS total_review_records,

        COUNT(DISTINCT r.order_id)
            AS total_reviewed_orders,

        COUNT(DISTINCT c.customer_unique_id)
            AS total_customers,

        SUM(
            CASE
                WHEN r.review_comment_message IS NOT NULL
                    AND TRIM(r.review_comment_message) <> ''
                THEN 1 ELSE 0
            END
        ) AS reviews_with_comments

    FROM order_reviews r

    INNER JOIN orders o
        ON r.order_id = o.order_id

    INNER JOIN customers c
        ON o.customer_id = c.customer_id

    WHERE r.review_score BETWEEN 1 AND 5

    GROUP BY r.review_score
)

SELECT
    review_score,
    satisfaction_level,
    sentiment_category,
    total_review_records,
    total_reviewed_orders,
    total_customers,
    reviews_with_comments,

    total_review_records - reviews_with_comments
        AS reviews_without_comments,

    ROUND(
        reviews_with_comments * 100.0 /
        NULLIF(total_review_records, 0),
        2
    ) AS comment_rate_pct,

    ROUND(
        total_review_records * 100.0 /
        NULLIF(SUM(total_review_records) OVER (), 0),
        2
    ) AS review_contribution_pct,

    ROUND(
        SUM(total_review_records * review_score) OVER () /
        NULLIF(SUM(total_review_records) OVER (), 0),
        2
    ) AS overall_avg_review_score

FROM review_summary

ORDER BY review_score DESC;

-- EDA-10.2: Monthly Customer Satisfaction Trends

WITH monthly_reviews AS (
    SELECT
        DATE_FORMAT(
            o.order_purchase_timestamp,
            '%Y-%m'
        ) AS purchase_month,

        COUNT(*) AS total_review_records,

        COUNT(DISTINCT r.order_id)
            AS total_reviewed_orders,

        COUNT(DISTINCT c.customer_unique_id)
            AS total_customers,

        AVG(r.review_score)
            AS avg_review_score,

        SUM(
            CASE
                WHEN r.review_score = 5
                THEN 1 ELSE 0
            END
        ) AS five_star_reviews,

        SUM(
            CASE
                WHEN r.review_score = 1
                THEN 1 ELSE 0
            END
        ) AS one_star_reviews,

        SUM(
            CASE
                WHEN r.review_score IN (4, 5)
                THEN 1 ELSE 0
            END
        ) AS positive_reviews,

        SUM(
            CASE
                WHEN r.review_score = 3
                THEN 1 ELSE 0
            END
        ) AS neutral_reviews,

        SUM(
            CASE
                WHEN r.review_score IN (1, 2)
                THEN 1 ELSE 0
            END
        ) AS negative_reviews,

        SUM(
            CASE
                WHEN r.review_comment_message IS NOT NULL
                    AND TRIM(r.review_comment_message) <> ''
                THEN 1 ELSE 0
            END
        ) AS reviews_with_comments

    FROM order_reviews r

    INNER JOIN orders o
        ON r.order_id = o.order_id

    INNER JOIN customers c
        ON o.customer_id = c.customer_id

    WHERE r.review_score BETWEEN 1 AND 5

    GROUP BY
        DATE_FORMAT(
            o.order_purchase_timestamp,
            '%Y-%m'
        )
)

SELECT
    purchase_month,
    total_review_records,
    total_reviewed_orders,
    total_customers,

    ROUND(avg_review_score, 2)
        AS avg_review_score,

    five_star_reviews,
    one_star_reviews,
    positive_reviews,
    neutral_reviews,
    negative_reviews,

    ROUND(
        positive_reviews * 100.0 /
        NULLIF(total_review_records, 0),
        2
    ) AS positive_review_rate_pct,

    ROUND(
        neutral_reviews * 100.0 /
        NULLIF(total_review_records, 0),
        2
    ) AS neutral_review_rate_pct,

    ROUND(
        negative_reviews * 100.0 /
        NULLIF(total_review_records, 0),
        2
    ) AS negative_review_rate_pct,

    reviews_with_comments,

    ROUND(
        reviews_with_comments * 100.0 /
        NULLIF(total_review_records, 0),
        2
    ) AS comment_rate_pct

FROM monthly_reviews

ORDER BY purchase_month;

-- EDA-10.3: Product Category-wise Customer Satisfaction

WITH order_review_summary AS (
    SELECT
        order_id,

        COUNT(*) AS total_review_records,

        AVG(review_score)
            AS avg_order_review_score,

        AVG(
            CASE
                WHEN review_score IN (4, 5)
                THEN 1.0 ELSE 0.0
            END
        ) AS positive_review_ratio,

        AVG(
            CASE
                WHEN review_score = 3
                THEN 1.0 ELSE 0.0
            END
        ) AS neutral_review_ratio,

        AVG(
            CASE
                WHEN review_score IN (1, 2)
                THEN 1.0 ELSE 0.0
            END
        ) AS negative_review_ratio

    FROM order_reviews

    WHERE review_score BETWEEN 1 AND 5

    GROUP BY order_id
),

order_categories AS (
    SELECT DISTINCT
        o.order_id,

        COALESCE(
            t.product_category_name_english,
            'Unknown'
        ) AS product_category

    FROM orders o

    INNER JOIN order_items i
        ON o.order_id = i.order_id

    INNER JOIN products p
        ON i.product_id = p.product_id

    LEFT JOIN product_category_name_translation t
        ON p.product_category_name =
            t.product_category_name

    WHERE o.order_status = 'delivered'
),

category_satisfaction AS (
    SELECT
        oc.product_category,

        COUNT(*) AS total_category_orders,

        COUNT(r.order_id)
            AS total_reviewed_orders,

        COALESCE(
            SUM(r.total_review_records), 0
        ) AS total_review_records,

        AVG(r.avg_order_review_score)
            AS avg_review_score,

        AVG(r.positive_review_ratio)
            AS positive_review_ratio,

        AVG(r.neutral_review_ratio)
            AS neutral_review_ratio,

        AVG(r.negative_review_ratio)
            AS negative_review_ratio,

        SUM(r.negative_review_ratio)
            AS negative_review_order_equivalents

    FROM order_categories oc

    LEFT JOIN order_review_summary r
        ON oc.order_id = r.order_id

    GROUP BY oc.product_category
),

marketplace_benchmark AS (
    SELECT
        AVG(r.avg_order_review_score)
            AS benchmark_review_score

    FROM order_review_summary r

    INNER JOIN orders o
        ON r.order_id = o.order_id

    WHERE o.order_status = 'delivered'
)

SELECT
    cs.product_category,
    cs.total_category_orders,
    cs.total_reviewed_orders,
    cs.total_review_records,

    ROUND(
        cs.total_reviewed_orders * 100.0 /
        NULLIF(cs.total_category_orders, 0),
        2
    ) AS review_coverage_pct,

    ROUND(cs.avg_review_score, 2)
        AS avg_review_score,

    ROUND(cs.positive_review_ratio * 100, 2)
        AS positive_review_rate_pct,

    ROUND(cs.neutral_review_ratio * 100, 2)
        AS neutral_review_rate_pct,

    ROUND(cs.negative_review_ratio * 100, 2)
        AS negative_review_rate_pct,

    ROUND(cs.negative_review_order_equivalents, 2)
        AS negative_review_order_equivalents,

    ROUND(
        cs.negative_review_order_equivalents * 100.0 /
        NULLIF(
            SUM(cs.negative_review_order_equivalents)
                OVER (),
            0
        ),
        2
    ) AS negative_review_contribution_pct,

    ROUND(mb.benchmark_review_score, 2)
        AS marketplace_benchmark,

    CASE
        WHEN cs.total_reviewed_orders = 0
            THEN 'No Reviews'

        WHEN cs.total_reviewed_orders < 100
            THEN 'Limited Review Data'

        WHEN cs.avg_review_score >=
            mb.benchmark_review_score
            THEN 'At or Above Benchmark'

        ELSE 'Below Benchmark'

    END AS satisfaction_classification

FROM category_satisfaction cs

CROSS JOIN marketplace_benchmark mb

ORDER BY
    avg_review_score DESC,
    total_reviewed_orders DESC,
    product_category;
    
    -- =============================================
-- EDA-11: Delivery vs Customer Satisfaction
-- =============================================

-- EDA-11.1: Delivery Status vs Customer Satisfaction

WITH order_review_summary AS (
    SELECT
        order_id,

        COUNT(*) AS total_review_records,

        AVG(review_score)
            AS avg_order_review_score,

        AVG(
            CASE
                WHEN review_score IN (4, 5)
                THEN 1.0 ELSE 0.0
            END
        ) AS positive_review_ratio,

        AVG(
            CASE
                WHEN review_score = 3
                THEN 1.0 ELSE 0.0
            END
        ) AS neutral_review_ratio,

        AVG(
            CASE
                WHEN review_score IN (1, 2)
                THEN 1.0 ELSE 0.0
            END
        ) AS negative_review_ratio

    FROM order_reviews

    WHERE review_score BETWEEN 1 AND 5

    GROUP BY order_id
),

delivery_data AS (
    SELECT
        order_id,

        TIMESTAMPDIFF(
            SECOND,
            order_purchase_timestamp,
            order_delivered_customer_date
        ) / 86400.0 AS actual_delivery_days,

        DATEDIFF(
            order_delivered_customer_date,
            order_estimated_delivery_date
        ) AS delivery_difference_days,

        CASE
            WHEN DATE(order_delivered_customer_date)
                 < DATE(order_estimated_delivery_date)
                THEN 'Early Delivery'

            WHEN DATE(order_delivered_customer_date)
                 = DATE(order_estimated_delivery_date)
                THEN 'On-Time Delivery'

            ELSE 'Late Delivery'

        END AS delivery_segment

    FROM orders

    WHERE order_status = 'delivered'

        AND order_purchase_timestamp IS NOT NULL

        AND order_delivered_customer_date IS NOT NULL

        AND order_estimated_delivery_date IS NOT NULL

        AND order_delivered_customer_date
            >= order_purchase_timestamp
),

delivery_satisfaction AS (
    SELECT
        d.delivery_segment,

        COUNT(*) AS total_delivered_orders,

        COUNT(r.order_id)
            AS total_reviewed_orders,

        COALESCE(
            SUM(r.total_review_records), 0
        ) AS total_review_records,

        AVG(d.actual_delivery_days)
            AS avg_delivery_days,

        AVG(d.delivery_difference_days)
            AS avg_delivery_difference_days,

        AVG(r.avg_order_review_score)
            AS avg_review_score,

        AVG(r.positive_review_ratio)
            AS positive_review_ratio,

        AVG(r.neutral_review_ratio)
            AS neutral_review_ratio,

        AVG(r.negative_review_ratio)
            AS negative_review_ratio,

        SUM(r.negative_review_ratio)
            AS negative_review_order_equivalents

    FROM delivery_data d

    LEFT JOIN order_review_summary r
        ON d.order_id = r.order_id

    GROUP BY d.delivery_segment
)

SELECT
    delivery_segment,
    total_delivered_orders,
    total_reviewed_orders,
    total_review_records,

    ROUND(
        total_reviewed_orders * 100.0 /
        NULLIF(total_delivered_orders, 0),
        2
    ) AS review_coverage_pct,

    ROUND(avg_delivery_days, 2)
        AS avg_delivery_days,

    ROUND(avg_delivery_difference_days, 2)
        AS avg_delivery_difference_days,

    ROUND(avg_review_score, 2)
        AS avg_review_score,

    ROUND(positive_review_ratio * 100, 2)
        AS positive_review_rate_pct,

    ROUND(neutral_review_ratio * 100, 2)
        AS neutral_review_rate_pct,

    ROUND(negative_review_ratio * 100, 2)
        AS negative_review_rate_pct,

    ROUND(negative_review_order_equivalents, 2)
        AS negative_review_order_equivalents,

    ROUND(
        negative_review_order_equivalents * 100.0 /
        NULLIF(
            SUM(negative_review_order_equivalents)
                OVER (),
            0
        ),
        2
    ) AS negative_review_contribution_pct,

    ROUND(
        total_delivered_orders * 100.0 /
        NULLIF(
            SUM(total_delivered_orders) OVER (),
            0
        ),
        2
    ) AS order_contribution_pct

FROM delivery_satisfaction

ORDER BY
    CASE delivery_segment
        WHEN 'Early Delivery' THEN 1
        WHEN 'On-Time Delivery' THEN 2
        WHEN 'Late Delivery' THEN 3
    END;
    
    -- EDA-11.2: Delivery Delay Severity vs Customer Satisfaction

WITH order_review_summary AS (
    SELECT
        order_id,

        COUNT(*) AS total_review_records,

        AVG(review_score)
            AS avg_order_review_score,

        AVG(
            CASE
                WHEN review_score IN (4, 5)
                THEN 1.0 ELSE 0.0
            END
        ) AS positive_review_ratio,

        AVG(
            CASE
                WHEN review_score = 3
                THEN 1.0 ELSE 0.0
            END
        ) AS neutral_review_ratio,

        AVG(
            CASE
                WHEN review_score IN (1, 2)
                THEN 1.0 ELSE 0.0
            END
        ) AS negative_review_ratio

    FROM order_reviews

    WHERE review_score BETWEEN 1 AND 5

    GROUP BY order_id
),

delivery_data AS (
    SELECT
        order_id,

        TIMESTAMPDIFF(
            SECOND,
            order_purchase_timestamp,
            order_delivered_customer_date
        ) / 86400.0 AS actual_delivery_days,

        DATEDIFF(
            order_delivered_customer_date,
            order_estimated_delivery_date
        ) AS delivery_difference_days

    FROM orders

    WHERE order_status = 'delivered'

        AND order_purchase_timestamp IS NOT NULL

        AND order_delivered_customer_date IS NOT NULL

        AND order_estimated_delivery_date IS NOT NULL

        AND order_delivered_customer_date
            >= order_purchase_timestamp
),

delay_segments AS (
    SELECT
        order_id,
        actual_delivery_days,
        delivery_difference_days,

        CASE
            WHEN delivery_difference_days < 0
                THEN 'Early Delivery'

            WHEN delivery_difference_days = 0
                THEN 'On-Time Delivery'

            WHEN delivery_difference_days BETWEEN 1 AND 3
                THEN 'Minor Delay (1-3 Days)'

            WHEN delivery_difference_days BETWEEN 4 AND 7
                THEN 'Moderate Delay (4-7 Days)'

            WHEN delivery_difference_days BETWEEN 8 AND 14
                THEN 'Major Delay (8-14 Days)'

            WHEN delivery_difference_days BETWEEN 15 AND 30
                THEN 'Severe Delay (15-30 Days)'

            ELSE 'Critical Delay (30+ Days)'

        END AS delay_segment

    FROM delivery_data
),

segment_satisfaction AS (
    SELECT
        d.delay_segment,

        COUNT(*) AS total_delivered_orders,

        COUNT(r.order_id)
            AS total_reviewed_orders,

        COALESCE(
            SUM(r.total_review_records), 0
        ) AS total_review_records,

        AVG(d.actual_delivery_days)
            AS avg_delivery_days,

        AVG(d.delivery_difference_days)
            AS avg_delivery_difference_days,

        AVG(r.avg_order_review_score)
            AS avg_review_score,

        AVG(r.positive_review_ratio)
            AS positive_review_ratio,

        AVG(r.neutral_review_ratio)
            AS neutral_review_ratio,

        AVG(r.negative_review_ratio)
            AS negative_review_ratio,

        SUM(r.negative_review_ratio)
            AS negative_review_order_equivalents

    FROM delay_segments d

    LEFT JOIN order_review_summary r
        ON d.order_id = r.order_id

    GROUP BY d.delay_segment
)

SELECT
    delay_segment,
    total_delivered_orders,
    total_reviewed_orders,
    total_review_records,

    ROUND(
        total_reviewed_orders * 100.0 /
        NULLIF(total_delivered_orders, 0),
        2
    ) AS review_coverage_pct,

    ROUND(avg_delivery_days, 2)
        AS avg_delivery_days,

    ROUND(avg_delivery_difference_days, 2)
        AS avg_delivery_difference_days,

    ROUND(avg_review_score, 2)
        AS avg_review_score,

    ROUND(positive_review_ratio * 100, 2)
        AS positive_review_rate_pct,

    ROUND(neutral_review_ratio * 100, 2)
        AS neutral_review_rate_pct,

    ROUND(negative_review_ratio * 100, 2)
        AS negative_review_rate_pct,

    ROUND(negative_review_order_equivalents, 2)
        AS negative_review_order_equivalents,

    ROUND(
        negative_review_order_equivalents * 100.0 /
        NULLIF(
            SUM(negative_review_order_equivalents)
                OVER (),
            0
        ),
        2
    ) AS negative_review_contribution_pct,

    ROUND(
        total_delivered_orders * 100.0 /
        NULLIF(
            SUM(total_delivered_orders) OVER (),
            0
        ),
        2
    ) AS order_contribution_pct

FROM segment_satisfaction

ORDER BY
    CASE delay_segment
        WHEN 'Early Delivery' THEN 1
        WHEN 'On-Time Delivery' THEN 2
        WHEN 'Minor Delay (1-3 Days)' THEN 3
        WHEN 'Moderate Delay (4-7 Days)' THEN 4
        WHEN 'Major Delay (8-14 Days)' THEN 5
        WHEN 'Severe Delay (15-30 Days)' THEN 6
        WHEN 'Critical Delay (30+ Days)' THEN 7
    END;
    
    -- EDA-11.3: Actual Delivery Duration vs Customer Satisfaction

WITH order_review_summary AS (
    SELECT
        order_id,

        COUNT(*) AS total_review_records,

        AVG(review_score)
            AS avg_order_review_score,

        AVG(
            CASE
                WHEN review_score IN (4, 5)
                THEN 1.0 ELSE 0.0
            END
        ) AS positive_review_ratio,

        AVG(
            CASE
                WHEN review_score = 3
                THEN 1.0 ELSE 0.0
            END
        ) AS neutral_review_ratio,

        AVG(
            CASE
                WHEN review_score IN (1, 2)
                THEN 1.0 ELSE 0.0
            END
        ) AS negative_review_ratio

    FROM order_reviews

    WHERE review_score BETWEEN 1 AND 5

    GROUP BY order_id
),

delivery_data AS (
    SELECT
        order_id,

        TIMESTAMPDIFF(
            SECOND,
            order_purchase_timestamp,
            order_delivered_customer_date
        ) / 86400.0 AS actual_delivery_days,

        TIMESTAMPDIFF(
            SECOND,
            order_purchase_timestamp,
            order_estimated_delivery_date
        ) / 86400.0 AS estimated_delivery_days,

        CASE
            WHEN DATE(order_delivered_customer_date)
                 > DATE(order_estimated_delivery_date)
                THEN 1
            ELSE 0
        END AS late_delivery_flag

    FROM orders

    WHERE order_status = 'delivered'

        AND order_purchase_timestamp IS NOT NULL

        AND order_delivered_customer_date IS NOT NULL

        AND order_estimated_delivery_date IS NOT NULL

        AND order_delivered_customer_date
            >= order_purchase_timestamp
),

duration_segments AS (
    SELECT
        order_id,
        actual_delivery_days,
        estimated_delivery_days,
        late_delivery_flag,

        CASE
            WHEN actual_delivery_days <= 3
                THEN 'Express Delivery (0-3 Days)'

            WHEN actual_delivery_days <= 7
                THEN 'Fast Delivery (>3-7 Days)'

            WHEN actual_delivery_days <= 14
                THEN 'Standard Delivery (>7-14 Days)'

            WHEN actual_delivery_days <= 21
                THEN 'Slow Delivery (>14-21 Days)'

            WHEN actual_delivery_days <= 30
                THEN 'Very Slow Delivery (>21-30 Days)'

            ELSE 'Extended Delivery (>30 Days)'

        END AS duration_segment

    FROM delivery_data
),

duration_satisfaction AS (
    SELECT
        d.duration_segment,

        COUNT(*) AS total_delivered_orders,

        COUNT(r.order_id)
            AS total_reviewed_orders,

        COALESCE(
            SUM(r.total_review_records), 0
        ) AS total_review_records,

        AVG(d.actual_delivery_days)
            AS avg_delivery_days,

        AVG(d.estimated_delivery_days)
            AS avg_estimated_delivery_days,

        SUM(d.late_delivery_flag)
            AS late_orders,

        AVG(r.avg_order_review_score)
            AS avg_review_score,

        AVG(r.positive_review_ratio)
            AS positive_review_ratio,

        AVG(r.neutral_review_ratio)
            AS neutral_review_ratio,

        AVG(r.negative_review_ratio)
            AS negative_review_ratio,

        SUM(r.negative_review_ratio)
            AS negative_review_order_equivalents

    FROM duration_segments d

    LEFT JOIN order_review_summary r
        ON d.order_id = r.order_id

    GROUP BY d.duration_segment
)

SELECT
    duration_segment,
    total_delivered_orders,
    total_reviewed_orders,
    total_review_records,

    ROUND(
        total_reviewed_orders * 100.0 /
        NULLIF(total_delivered_orders, 0),
        2
    ) AS review_coverage_pct,

    ROUND(avg_delivery_days, 2)
        AS avg_delivery_days,

    ROUND(avg_estimated_delivery_days, 2)
        AS avg_estimated_delivery_days,

    late_orders,

    ROUND(
        late_orders * 100.0 /
        NULLIF(total_delivered_orders, 0),
        2
    ) AS late_delivery_rate_pct,

    ROUND(avg_review_score, 2)
        AS avg_review_score,

    ROUND(positive_review_ratio * 100, 2)
        AS positive_review_rate_pct,

    ROUND(neutral_review_ratio * 100, 2)
        AS neutral_review_rate_pct,

    ROUND(negative_review_ratio * 100, 2)
        AS negative_review_rate_pct,

    ROUND(negative_review_order_equivalents, 2)
        AS negative_review_order_equivalents,

    ROUND(
        negative_review_order_equivalents * 100.0 /
        NULLIF(
            SUM(negative_review_order_equivalents)
                OVER (),
            0
        ),
        2
    ) AS negative_review_contribution_pct,

    ROUND(
        total_delivered_orders * 100.0 /
        NULLIF(
            SUM(total_delivered_orders) OVER (),
            0
        ),
        2
    ) AS order_contribution_pct

FROM duration_satisfaction

ORDER BY
    CASE duration_segment
        WHEN 'Express Delivery (0-3 Days)' THEN 1
        WHEN 'Fast Delivery (>3-7 Days)' THEN 2
        WHEN 'Standard Delivery (>7-14 Days)' THEN 3
        WHEN 'Slow Delivery (>14-21 Days)' THEN 4
        WHEN 'Very Slow Delivery (>21-30 Days)' THEN 5
        WHEN 'Extended Delivery (>30 Days)' THEN 6
    END;
    
    -- =============================================
-- EDA-12: Revenue Concentration (Pareto Analysis)
-- =============================================

-- EDA-12.1: Product Revenue Concentration

WITH product_revenue AS (
    SELECT
        i.product_id,

        SUM(i.price) AS total_revenue,

        COUNT(*) AS total_items_sold,

        COUNT(DISTINCT i.order_id)
            AS total_orders

    FROM order_items i

    INNER JOIN orders o
        ON i.order_id = o.order_id

    WHERE o.order_status = 'delivered'

    GROUP BY i.product_id
),

ranked_products AS (
    SELECT
        product_id,
        total_revenue,
        total_items_sold,
        total_orders,

        ROW_NUMBER() OVER (
            ORDER BY total_revenue DESC,
                     product_id
        ) AS product_rank,

        SUM(total_revenue) OVER ()
            AS marketplace_revenue,

        SUM(total_revenue) OVER (
            ORDER BY total_revenue DESC,
                     product_id
            ROWS BETWEEN UNBOUNDED PRECEDING
                     AND CURRENT ROW
        ) AS cumulative_revenue

    FROM product_revenue
),

classified_products AS (
    SELECT
        product_id,
        total_revenue,
        total_items_sold,
        total_orders,
        product_rank,
        marketplace_revenue,
        cumulative_revenue,

        CASE
            WHEN cumulative_revenue - total_revenue
                 < marketplace_revenue * 0.80
                THEN 'Class A - High Revenue'

            WHEN cumulative_revenue - total_revenue
                 < marketplace_revenue * 0.95
                THEN 'Class B - Medium Revenue'

            ELSE 'Class C - Low Revenue'

        END AS revenue_class

    FROM ranked_products
),

class_summary AS (
    SELECT
        revenue_class,

        COUNT(*) AS total_products,

        SUM(total_revenue)
            AS total_revenue,

        SUM(total_items_sold)
            AS total_items_sold,

        AVG(total_revenue)
            AS avg_revenue_per_product,

        MIN(total_revenue)
            AS min_product_revenue,

        MAX(total_revenue)
            AS max_product_revenue,

        MIN(product_rank)
            AS starting_rank,

        MAX(product_rank)
            AS ending_rank

    FROM classified_products

    GROUP BY revenue_class
)

SELECT
    revenue_class,
    total_products,

    ROUND(
        total_products * 100.0 /
        NULLIF(SUM(total_products) OVER (), 0),
        2
    ) AS product_contribution_pct,

    ROUND(total_revenue, 2)
        AS total_revenue,

    ROUND(
        total_revenue * 100.0 /
        NULLIF(SUM(total_revenue) OVER (), 0),
        2
    ) AS revenue_contribution_pct,

    total_items_sold,

    ROUND(avg_revenue_per_product, 2)
        AS avg_revenue_per_product,

    ROUND(min_product_revenue, 2)
        AS min_product_revenue,

    ROUND(max_product_revenue, 2)
        AS max_product_revenue,

    starting_rank,
    ending_rank,

    SUM(total_products) OVER (
        ORDER BY starting_rank
        ROWS BETWEEN UNBOUNDED PRECEDING
                 AND CURRENT ROW
    ) AS cumulative_products,

    ROUND(
        SUM(total_products) OVER (
            ORDER BY starting_rank
            ROWS BETWEEN UNBOUNDED PRECEDING
                     AND CURRENT ROW
        ) * 100.0 /
        NULLIF(SUM(total_products) OVER (), 0),
        2
    ) AS cumulative_product_pct,

    ROUND(
        SUM(total_revenue) OVER (
            ORDER BY starting_rank
            ROWS BETWEEN UNBOUNDED PRECEDING
                     AND CURRENT ROW
        ) * 100.0 /
        NULLIF(SUM(total_revenue) OVER (), 0),
        4
    ) AS cumulative_revenue_pct

FROM class_summary

ORDER BY starting_rank;

-- EDA-12.2: Seller Revenue Concentration

WITH seller_revenue AS (
    SELECT
        i.seller_id,

        SUM(i.price) AS total_revenue,

        COUNT(*) AS total_items_sold,

        COUNT(DISTINCT i.order_id)
            AS total_orders

    FROM order_items i

    INNER JOIN orders o
        ON i.order_id = o.order_id

    WHERE o.order_status = 'delivered'

    GROUP BY i.seller_id
),

ranked_sellers AS (
    SELECT
        seller_id,
        total_revenue,
        total_items_sold,
        total_orders,

        ROW_NUMBER() OVER (
            ORDER BY total_revenue DESC,
                     seller_id
        ) AS seller_rank,

        SUM(total_revenue) OVER ()
            AS marketplace_revenue,

        SUM(total_revenue) OVER (
            ORDER BY total_revenue DESC,
                     seller_id
            ROWS BETWEEN UNBOUNDED PRECEDING
                     AND CURRENT ROW
        ) AS cumulative_revenue

    FROM seller_revenue
),

classified_sellers AS (
    SELECT
        seller_id,
        total_revenue,
        total_items_sold,
        total_orders,
        seller_rank,
        marketplace_revenue,
        cumulative_revenue,

        CASE
            WHEN cumulative_revenue - total_revenue
                 < marketplace_revenue * 0.80
                THEN 'Class A - High Revenue'

            WHEN cumulative_revenue - total_revenue
                 < marketplace_revenue * 0.95
                THEN 'Class B - Medium Revenue'

            ELSE 'Class C - Low Revenue'

        END AS revenue_class

    FROM ranked_sellers
),

class_summary AS (
    SELECT
        revenue_class,

        COUNT(*) AS total_sellers,

        SUM(total_revenue)
            AS total_revenue,

        SUM(total_items_sold)
            AS total_items_sold,

        AVG(total_revenue)
            AS avg_revenue_per_seller,

        MIN(total_revenue)
            AS min_seller_revenue,

        MAX(total_revenue)
            AS max_seller_revenue,

        MIN(seller_rank)
            AS starting_rank,

        MAX(seller_rank)
            AS ending_rank

    FROM classified_sellers

    GROUP BY revenue_class
)

SELECT
    revenue_class,
    total_sellers,

    ROUND(
        total_sellers * 100.0 /
        NULLIF(SUM(total_sellers) OVER (), 0),
        2
    ) AS seller_contribution_pct,

    ROUND(total_revenue, 2)
        AS total_revenue,

    ROUND(
        total_revenue * 100.0 /
        NULLIF(SUM(total_revenue) OVER (), 0),
        2
    ) AS revenue_contribution_pct,

    total_items_sold,

    ROUND(avg_revenue_per_seller, 2)
        AS avg_revenue_per_seller,

    ROUND(min_seller_revenue, 2)
        AS min_seller_revenue,

    ROUND(max_seller_revenue, 2)
        AS max_seller_revenue,

    starting_rank,
    ending_rank,

    SUM(total_sellers) OVER (
        ORDER BY starting_rank
        ROWS BETWEEN UNBOUNDED PRECEDING
                 AND CURRENT ROW
    ) AS cumulative_sellers,

    ROUND(
        SUM(total_sellers) OVER (
            ORDER BY starting_rank
            ROWS BETWEEN UNBOUNDED PRECEDING
                     AND CURRENT ROW
        ) * 100.0 /
        NULLIF(SUM(total_sellers) OVER (), 0),
        2
    ) AS cumulative_seller_pct,

    ROUND(
        SUM(total_revenue) OVER (
            ORDER BY starting_rank
            ROWS BETWEEN UNBOUNDED PRECEDING
                     AND CURRENT ROW
        ) * 100.0 /
        NULLIF(SUM(total_revenue) OVER (), 0),
        4
    ) AS cumulative_revenue_pct

FROM class_summary

ORDER BY starting_rank;

-- EDA-12.3: Customer Revenue Concentration

WITH customer_revenue AS (
    SELECT
        c.customer_unique_id,

        SUM(i.price) AS total_revenue,

        COUNT(*) AS total_items_purchased,

        COUNT(DISTINCT o.order_id)
            AS total_orders

    FROM order_items i

    INNER JOIN orders o
        ON i.order_id = o.order_id

    INNER JOIN customers c
        ON o.customer_id = c.customer_id

    WHERE o.order_status = 'delivered'

    GROUP BY c.customer_unique_id
),

ranked_customers AS (
    SELECT
        customer_unique_id,
        total_revenue,
        total_items_purchased,
        total_orders,

        ROW_NUMBER() OVER (
            ORDER BY total_revenue DESC,
                     customer_unique_id
        ) AS customer_rank,

        SUM(total_revenue) OVER ()
            AS marketplace_revenue,

        SUM(total_revenue) OVER (
            ORDER BY total_revenue DESC,
                     customer_unique_id
            ROWS BETWEEN UNBOUNDED PRECEDING
                     AND CURRENT ROW
        ) AS cumulative_revenue

    FROM customer_revenue
),

classified_customers AS (
    SELECT
        customer_unique_id,
        total_revenue,
        total_items_purchased,
        total_orders,
        customer_rank,
        marketplace_revenue,
        cumulative_revenue,

        CASE
            WHEN cumulative_revenue - total_revenue
                 < marketplace_revenue * 0.80
                THEN 'Class A - High Revenue'

            WHEN cumulative_revenue - total_revenue
                 < marketplace_revenue * 0.95
                THEN 'Class B - Medium Revenue'

            ELSE 'Class C - Low Revenue'

        END AS revenue_class

    FROM ranked_customers
),

class_summary AS (
    SELECT
        revenue_class,

        COUNT(*) AS total_customers,

        SUM(total_revenue)
            AS total_revenue,

        SUM(total_orders)
            AS total_orders,

        SUM(total_items_purchased)
            AS total_items_purchased,

        AVG(total_revenue)
            AS avg_revenue_per_customer,

        MIN(total_revenue)
            AS min_customer_revenue,

        MAX(total_revenue)
            AS max_customer_revenue,

        MIN(customer_rank)
            AS starting_rank,

        MAX(customer_rank)
            AS ending_rank

    FROM classified_customers

    GROUP BY revenue_class
)

SELECT
    revenue_class,
    total_customers,

    ROUND(
        total_customers * 100.0 /
        NULLIF(SUM(total_customers) OVER (), 0),
        2
    ) AS customer_contribution_pct,

    ROUND(total_revenue, 2)
        AS total_revenue,

    ROUND(
        total_revenue * 100.0 /
        NULLIF(SUM(total_revenue) OVER (), 0),
        2
    ) AS revenue_contribution_pct,

    total_orders,
    total_items_purchased,

    ROUND(avg_revenue_per_customer, 2)
        AS avg_revenue_per_customer,

    ROUND(min_customer_revenue, 2)
        AS min_customer_revenue,

    ROUND(max_customer_revenue, 2)
        AS max_customer_revenue,

    ROUND(
        total_orders * 1.0 /
        NULLIF(total_customers, 0),
        2
    ) AS avg_orders_per_customer,

    ROUND(
        total_revenue /
        NULLIF(total_orders, 0),
        2
    ) AS avg_order_value,

    starting_rank,
    ending_rank,

    SUM(total_customers) OVER (
        ORDER BY starting_rank
        ROWS BETWEEN UNBOUNDED PRECEDING
                 AND CURRENT ROW
    ) AS cumulative_customers,

    ROUND(
        SUM(total_customers) OVER (
            ORDER BY starting_rank
            ROWS BETWEEN UNBOUNDED PRECEDING
                     AND CURRENT ROW
        ) * 100.0 /
        NULLIF(SUM(total_customers) OVER (), 0),
        2
    ) AS cumulative_customer_pct,

    ROUND(
        SUM(total_revenue) OVER (
            ORDER BY starting_rank
            ROWS BETWEEN UNBOUNDED PRECEDING
                     AND CURRENT ROW
        ) * 100.0 /
        NULLIF(SUM(total_revenue) OVER (), 0),
        4
    ) AS cumulative_revenue_pct

FROM class_summary

ORDER BY starting_rank;

-- =============================================
-- EDA-13: Cancellation Analysis
-- =============================================

-- EDA-13.1: Monthly Order Cancellation Trends

WITH monthly_orders AS (
    SELECT
        DATE_FORMAT(
            order_purchase_timestamp,
            '%Y-%m'
        ) AS purchase_month,

        COUNT(*) AS total_orders,

        SUM(
            CASE
                WHEN order_status = 'delivered'
                THEN 1 ELSE 0
            END
        ) AS delivered_orders,

        SUM(
            CASE
                WHEN order_status = 'canceled'
                THEN 1 ELSE 0
            END
        ) AS canceled_orders,

        SUM(
            CASE
                WHEN order_status = 'unavailable'
                THEN 1 ELSE 0
            END
        ) AS unavailable_orders,

        SUM(
            CASE
                WHEN order_status NOT IN (
                    'delivered',
                    'canceled',
                    'unavailable'
                )
                THEN 1 ELSE 0
            END
        ) AS other_status_orders

    FROM orders

    GROUP BY DATE_FORMAT(
        order_purchase_timestamp,
        '%Y-%m'
    )
),

monthly_rates AS (
    SELECT
        purchase_month,
        total_orders,
        delivered_orders,
        canceled_orders,
        unavailable_orders,
        other_status_orders,

        canceled_orders * 100.0 /
        NULLIF(total_orders, 0)
            AS cancellation_rate,

        unavailable_orders * 100.0 /
        NULLIF(total_orders, 0)
            AS unavailability_rate,

        (canceled_orders + unavailable_orders)
        * 100.0 /
        NULLIF(total_orders, 0)
            AS combined_unsuccessful_rate,

        SUM(canceled_orders) OVER () * 100.0 /
        NULLIF(SUM(total_orders) OVER (), 0)
            AS marketplace_cancellation_rate,

        SUM(canceled_orders) OVER ()
            AS marketplace_canceled_orders

    FROM monthly_orders
)

SELECT
    purchase_month,
    total_orders,
    delivered_orders,
    canceled_orders,
    unavailable_orders,
    other_status_orders,

    ROUND(cancellation_rate, 2)
        AS cancellation_rate_pct,

    ROUND(unavailability_rate, 2)
        AS unavailability_rate_pct,

    ROUND(combined_unsuccessful_rate, 2)
        AS combined_unsuccessful_rate_pct,

    ROUND(marketplace_cancellation_rate, 2)
        AS marketplace_cancellation_rate_pct,

    ROUND(
        cancellation_rate -
        marketplace_cancellation_rate,
        2
    ) AS cancellation_rate_difference_pp,

    ROUND(
        canceled_orders * 100.0 /
        NULLIF(marketplace_canceled_orders, 0),
        2
    ) AS cancellation_contribution_pct,

    CASE
        WHEN total_orders < 100
            THEN 'Limited Order Data'

        WHEN cancellation_rate >
             marketplace_cancellation_rate
            THEN 'Above Benchmark'

        WHEN cancellation_rate <
             marketplace_cancellation_rate
            THEN 'Below Benchmark'

        ELSE 'At Benchmark'

    END AS cancellation_performance

FROM monthly_rates

ORDER BY purchase_month;

-- EDA-13.2: Geographical Cancellation Analysis

WITH state_orders AS (
    SELECT
        c.customer_state,

        COUNT(*) AS total_orders,

        SUM(
            CASE
                WHEN o.order_status = 'delivered'
                THEN 1 ELSE 0
            END
        ) AS delivered_orders,

        SUM(
            CASE
                WHEN o.order_status = 'canceled'
                THEN 1 ELSE 0
            END
        ) AS canceled_orders,

        SUM(
            CASE
                WHEN o.order_status = 'unavailable'
                THEN 1 ELSE 0
            END
        ) AS unavailable_orders,

        SUM(
            CASE
                WHEN o.order_status NOT IN (
                    'delivered',
                    'canceled',
                    'unavailable'
                )
                THEN 1 ELSE 0
            END
        ) AS other_status_orders

    FROM orders o

    INNER JOIN customers c
        ON o.customer_id = c.customer_id

    GROUP BY c.customer_state
),

state_rates AS (
    SELECT
        customer_state,
        total_orders,
        delivered_orders,
        canceled_orders,
        unavailable_orders,
        other_status_orders,

        canceled_orders * 100.0 /
        NULLIF(total_orders, 0)
            AS cancellation_rate,

        unavailable_orders * 100.0 /
        NULLIF(total_orders, 0)
            AS unavailability_rate,

        (canceled_orders + unavailable_orders)
        * 100.0 /
        NULLIF(total_orders, 0)
            AS combined_unsuccessful_rate,

        SUM(canceled_orders) OVER () * 100.0 /
        NULLIF(SUM(total_orders) OVER (), 0)
            AS marketplace_cancellation_rate,

        SUM(canceled_orders) OVER ()
            AS marketplace_canceled_orders,

        SUM(total_orders) OVER ()
            AS marketplace_total_orders

    FROM state_orders
)

SELECT
    customer_state,
    total_orders,
    delivered_orders,
    canceled_orders,
    unavailable_orders,
    other_status_orders,

    ROUND(cancellation_rate, 2)
        AS cancellation_rate_pct,

    ROUND(unavailability_rate, 2)
        AS unavailability_rate_pct,

    ROUND(combined_unsuccessful_rate, 2)
        AS combined_unsuccessful_rate_pct,

    ROUND(marketplace_cancellation_rate, 2)
        AS marketplace_cancellation_rate_pct,

    ROUND(
        cancellation_rate -
        marketplace_cancellation_rate,
        2
    ) AS cancellation_rate_difference_pp,

    ROUND(
        canceled_orders * 100.0 /
        NULLIF(marketplace_canceled_orders, 0),
        2
    ) AS cancellation_contribution_pct,

    ROUND(
        total_orders * 100.0 /
        NULLIF(marketplace_total_orders, 0),
        2
    ) AS order_contribution_pct,

    ROUND(
        cancellation_rate /
        NULLIF(marketplace_cancellation_rate, 0),
        2
    ) AS cancellation_risk_ratio,

    DENSE_RANK() OVER (
        ORDER BY canceled_orders DESC
    ) AS cancellation_volume_rank,

    DENSE_RANK() OVER (
        ORDER BY cancellation_rate DESC
    ) AS cancellation_rate_rank,

    CASE
        WHEN total_orders < 100
            THEN 'Limited Order Data'

        WHEN cancellation_rate >
             marketplace_cancellation_rate
            THEN 'Above Benchmark'

        WHEN cancellation_rate <
             marketplace_cancellation_rate
            THEN 'Below Benchmark'

        ELSE 'At Benchmark'

    END AS cancellation_performance

FROM state_rates

ORDER BY
    canceled_orders DESC,
    cancellation_rate DESC,
    customer_state;
    
    -- EDA-13.3: Product Category-wise Cancellation Analysis

WITH order_categories AS (
    SELECT
        o.order_id,
        o.order_status,

        CASE
            WHEN i.order_id IS NULL
                THEN 'No Item Records'

            ELSE COALESCE(
                t.product_category_name_english,
                'Unknown'
            )
        END AS product_category,

        SUM(i.price) AS merchandise_value

    FROM orders o

    LEFT JOIN order_items i
        ON o.order_id = i.order_id

    LEFT JOIN products p
        ON i.product_id = p.product_id

    LEFT JOIN product_category_name_translation t
        ON p.product_category_name =
           t.product_category_name

    GROUP BY
        o.order_id,
        o.order_status,
        product_category
),

category_summary AS (
    SELECT
        product_category,

        COUNT(*) AS total_orders,

        SUM(
            CASE
                WHEN order_status = 'delivered'
                THEN 1 ELSE 0
            END
        ) AS delivered_orders,

        SUM(
            CASE
                WHEN order_status = 'canceled'
                THEN 1 ELSE 0
            END
        ) AS canceled_orders,

        SUM(
            CASE
                WHEN order_status = 'unavailable'
                THEN 1 ELSE 0
            END
        ) AS unavailable_orders,

        SUM(
            CASE
                WHEN order_status NOT IN (
                    'delivered',
                    'canceled',
                    'unavailable'
                )
                THEN 1 ELSE 0
            END
        ) AS other_status_orders,

        SUM(
            CASE
                WHEN order_status = 'canceled'
                THEN merchandise_value
                ELSE NULL
            END
        ) AS canceled_merchandise_value,

        SUM(
            CASE
                WHEN order_status = 'unavailable'
                THEN merchandise_value
                ELSE NULL
            END
        ) AS unavailable_merchandise_value

    FROM order_categories

    GROUP BY product_category
),

marketplace_benchmark AS (
    SELECT
        COUNT(*) AS marketplace_total_orders,

        SUM(
            CASE
                WHEN order_status = 'canceled'
                THEN 1 ELSE 0
            END
        ) AS marketplace_canceled_orders,

        SUM(
            CASE
                WHEN order_status = 'canceled'
                THEN 1 ELSE 0
            END
        ) * 100.0 /
        NULLIF(COUNT(*), 0)
            AS marketplace_cancellation_rate

    FROM orders
),

category_rates AS (
    SELECT
        cs.*,

        canceled_orders * 100.0 /
        NULLIF(total_orders, 0)
            AS cancellation_rate,

        unavailable_orders * 100.0 /
        NULLIF(total_orders, 0)
            AS unavailability_rate,

        (canceled_orders + unavailable_orders)
        * 100.0 /
        NULLIF(total_orders, 0)
            AS combined_unsuccessful_rate

    FROM category_summary cs
)

SELECT
    cr.product_category,
    cr.total_orders,
    cr.delivered_orders,
    cr.canceled_orders,
    cr.unavailable_orders,
    cr.other_status_orders,

    ROUND(cr.cancellation_rate, 2)
        AS cancellation_rate_pct,

    ROUND(cr.unavailability_rate, 2)
        AS unavailability_rate_pct,

    ROUND(cr.combined_unsuccessful_rate, 2)
        AS combined_unsuccessful_rate_pct,

    ROUND(mb.marketplace_cancellation_rate, 2)
        AS marketplace_cancellation_rate_pct,

    ROUND(
        cr.cancellation_rate -
        mb.marketplace_cancellation_rate,
        2
    ) AS cancellation_rate_difference_pp,

    ROUND(
        cr.cancellation_rate /
        NULLIF(mb.marketplace_cancellation_rate, 0),
        2
    ) AS cancellation_risk_ratio,

    ROUND(cr.canceled_merchandise_value, 2)
        AS canceled_merchandise_value,

    ROUND(cr.unavailable_merchandise_value, 2)
        AS unavailable_merchandise_value,

    ROUND(
        cr.canceled_orders * 100.0 /
        NULLIF(mb.marketplace_canceled_orders, 0),
        2
    ) AS marketplace_cancellations_associated_pct,

    CASE
        WHEN cr.product_category = 'No Item Records'
            THEN 'Category Not Identifiable'

        WHEN cr.total_orders < 100
            THEN 'Limited Order Data'

        WHEN cr.cancellation_rate >
             mb.marketplace_cancellation_rate
            THEN 'Above Benchmark'

        WHEN cr.cancellation_rate <
             mb.marketplace_cancellation_rate
            THEN 'Below Benchmark'

        ELSE 'At Benchmark'

    END AS cancellation_performance

FROM category_rates cr

CROSS JOIN marketplace_benchmark mb

ORDER BY
    cr.canceled_orders DESC,
    cr.cancellation_rate DESC,
    cr.product_category;
    
    -- =============================================
-- EDA-14: Seasonal Analysis
-- =============================================

-- EDA-14.1: Day-of-Week Sales Performance

WITH order_sales AS (
    SELECT
        o.order_id,
        c.customer_unique_id,

        DATE(o.order_purchase_timestamp)
            AS purchase_date,

        WEEKDAY(o.order_purchase_timestamp) + 1
            AS day_number,

        DAYNAME(o.order_purchase_timestamp)
            AS day_name,

        SUM(i.price) AS order_revenue,

        COUNT(*) AS total_items

    FROM orders o

    INNER JOIN order_items i
        ON o.order_id = i.order_id

    INNER JOIN customers c
        ON o.customer_id = c.customer_id

    WHERE o.order_status = 'delivered'

    GROUP BY
        o.order_id,
        c.customer_unique_id,
        purchase_date,
        day_number,
        day_name
),

daily_performance AS (
    SELECT
        day_number,
        day_name,

        CASE
            WHEN day_number IN (6, 7)
                THEN 'Weekend'
            ELSE 'Weekday'
        END AS day_type,

        COUNT(DISTINCT purchase_date)
            AS active_purchase_dates,

        COUNT(*) AS total_orders,

        COUNT(DISTINCT customer_unique_id)
            AS total_customers,

        SUM(order_revenue)
            AS total_revenue,

        SUM(total_items)
            AS total_items_sold

    FROM order_sales

    GROUP BY
        day_number,
        day_name,
        day_type
)

SELECT
    day_number,
    day_name,
    day_type,
    active_purchase_dates,
    total_orders,
    total_customers,

    ROUND(total_revenue, 2)
        AS total_revenue,

    total_items_sold,

    ROUND(
        total_revenue /
        NULLIF(total_orders, 0),
        2
    ) AS avg_order_value,

    ROUND(
        total_orders * 1.0 /
        NULLIF(active_purchase_dates, 0),
        2
    ) AS avg_orders_per_active_day,

    ROUND(
        total_revenue /
        NULLIF(active_purchase_dates, 0),
        2
    ) AS avg_revenue_per_active_day,

    ROUND(
        total_revenue * 100.0 /
        NULLIF(SUM(total_revenue) OVER (), 0),
        2
    ) AS revenue_contribution_pct,

    ROUND(
        total_orders * 100.0 /
        NULLIF(SUM(total_orders) OVER (), 0),
        2
    ) AS order_contribution_pct,

    DENSE_RANK() OVER (
        ORDER BY total_revenue DESC
    ) AS revenue_rank,

    DENSE_RANK() OVER (
        ORDER BY total_orders DESC
    ) AS order_rank,

    DENSE_RANK() OVER (
        ORDER BY total_revenue /
        NULLIF(active_purchase_dates, 0) DESC
    ) AS daily_revenue_rank

FROM daily_performance

ORDER BY day_number;

-- EDA-14.2: Hour-of-Day Sales Performance

WITH order_sales AS (
    SELECT
        o.order_id,
        c.customer_unique_id,

        DATE(o.order_purchase_timestamp)
            AS purchase_date,

        HOUR(o.order_purchase_timestamp)
            AS purchase_hour,

        SUM(i.price) AS order_revenue,

        COUNT(*) AS total_items

    FROM orders o

    INNER JOIN order_items i
        ON o.order_id = i.order_id

    INNER JOIN customers c
        ON o.customer_id = c.customer_id

    WHERE o.order_status = 'delivered'

    GROUP BY
        o.order_id,
        c.customer_unique_id,
        purchase_date,
        purchase_hour
),

hourly_performance AS (
    SELECT
        purchase_hour,

        CASE
            WHEN purchase_hour BETWEEN 0 AND 5
                THEN 'Night'

            WHEN purchase_hour BETWEEN 6 AND 11
                THEN 'Morning'

            WHEN purchase_hour BETWEEN 12 AND 17
                THEN 'Afternoon'

            ELSE 'Evening'

        END AS time_period,

        COUNT(DISTINCT purchase_date)
            AS active_purchase_dates,

        COUNT(*) AS total_orders,

        COUNT(DISTINCT customer_unique_id)
            AS total_customers,

        SUM(order_revenue)
            AS total_revenue,

        SUM(total_items)
            AS total_items_sold

    FROM order_sales

    GROUP BY
        purchase_hour,
        time_period
)

SELECT
    purchase_hour,

    CONCAT(
        LPAD(purchase_hour, 2, '0'),
        ':00 - ',
        LPAD(purchase_hour, 2, '0'),
        ':59'
    ) AS hour_range,

    time_period,
    active_purchase_dates,
    total_orders,
    total_customers,

    ROUND(total_revenue, 2)
        AS total_revenue,

    total_items_sold,

    ROUND(
        total_revenue /
        NULLIF(total_orders, 0),
        2
    ) AS avg_order_value,

    ROUND(
        total_orders * 1.0 /
        NULLIF(active_purchase_dates, 0),
        2
    ) AS avg_orders_per_active_hour,

    ROUND(
        total_revenue /
        NULLIF(active_purchase_dates, 0),
        2
    ) AS avg_revenue_per_active_hour,

    ROUND(
        total_revenue * 100.0 /
        NULLIF(SUM(total_revenue) OVER (), 0),
        2
    ) AS revenue_contribution_pct,

    ROUND(
        total_orders * 100.0 /
        NULLIF(SUM(total_orders) OVER (), 0),
        2
    ) AS order_contribution_pct,

    DENSE_RANK() OVER (
        ORDER BY total_revenue DESC
    ) AS revenue_rank,

    DENSE_RANK() OVER (
        ORDER BY total_orders DESC
    ) AS order_rank,

    DENSE_RANK() OVER (
        ORDER BY total_revenue /
        NULLIF(active_purchase_dates, 0) DESC
    ) AS hourly_revenue_rank

FROM hourly_performance

ORDER BY purchase_hour;

-- EDA-14.3: Monthly and Quarterly Seasonality

WITH monthly_sales AS (
    SELECT
        YEAR(o.order_purchase_timestamp)
            AS sales_year,

        MONTH(o.order_purchase_timestamp)
            AS month_number,

        MONTHNAME(o.order_purchase_timestamp)
            AS month_name,

        QUARTER(o.order_purchase_timestamp)
            AS quarter_number,

        SUM(i.price) AS monthly_revenue,

        COUNT(DISTINCT o.order_id)
            AS monthly_orders,

        COUNT(*) AS monthly_items

    FROM orders o

    INNER JOIN order_items i
        ON o.order_id = i.order_id

    WHERE o.order_status = 'delivered'

      AND o.order_purchase_timestamp >= '2017-01-01'
      AND o.order_purchase_timestamp < '2018-09-01'

    GROUP BY
        sales_year,
        month_number,
        month_name,
        quarter_number
),

reference_periods AS (
    SELECT
        '2017 Full Year' AS analysis_period,
        ms.*

    FROM monthly_sales ms

    WHERE sales_year = 2017

    UNION ALL

    SELECT
        'Jan-Aug Comparison' AS analysis_period,
        ms.*

    FROM monthly_sales ms

    WHERE month_number BETWEEN 1 AND 8
),

period_metrics AS (
    SELECT
        analysis_period,
        sales_year,
        month_number,
        month_name,
        quarter_number,
        monthly_revenue,
        monthly_orders,
        monthly_items,

        AVG(monthly_revenue) OVER (
            PARTITION BY
                analysis_period,
                sales_year
        ) AS period_avg_monthly_revenue,

        SUM(monthly_revenue) OVER (
            PARTITION BY
                analysis_period,
                sales_year
        ) AS period_total_revenue,

        SUM(monthly_revenue) OVER (
            PARTITION BY
                analysis_period,
                sales_year,
                quarter_number
        ) AS quarter_revenue,

        SUM(monthly_orders) OVER (
            PARTITION BY
                analysis_period,
                sales_year,
                quarter_number
        ) AS quarter_orders,

        COUNT(*) OVER (
            PARTITION BY
                analysis_period,
                sales_year,
                quarter_number
        ) AS months_in_quarter,

        DENSE_RANK() OVER (
            PARTITION BY
                analysis_period,
                sales_year
            ORDER BY monthly_revenue DESC
        ) AS monthly_revenue_rank

    FROM reference_periods
)

SELECT
    analysis_period,
    sales_year,
    month_number,
    month_name,

    CONCAT('Q', quarter_number)
        AS sales_quarter,

    ROUND(monthly_revenue, 2)
        AS monthly_revenue,

    monthly_orders,
    monthly_items,

    ROUND(
        monthly_revenue /
        NULLIF(monthly_orders, 0),
        2
    ) AS avg_order_value,

    ROUND(period_avg_monthly_revenue, 2)
        AS period_avg_monthly_revenue,

    ROUND(
        monthly_revenue * 100.0 /
        NULLIF(period_avg_monthly_revenue, 0),
        2
    ) AS monthly_sales_index,

    ROUND(
        monthly_revenue * 100.0 /
        NULLIF(period_total_revenue, 0),
        2
    ) AS monthly_revenue_contribution_pct,

    ROUND(quarter_revenue, 2)
        AS quarter_revenue,

    quarter_orders,
    months_in_quarter,

    ROUND(
        quarter_revenue /
        NULLIF(months_in_quarter, 0),
        2
    ) AS quarter_avg_monthly_revenue,

    ROUND(
        quarter_revenue * 100.0 /
        NULLIF(period_total_revenue, 0),
        2
    ) AS quarter_revenue_contribution_pct,

    CASE
        WHEN months_in_quarter = 3
            THEN 'Complete Quarter'
        ELSE 'Partial Quarter'
    END AS quarter_coverage,

    monthly_revenue_rank,

    CASE
        WHEN monthly_revenue >
             period_avg_monthly_revenue
            THEN 'Above Period Average'

        WHEN monthly_revenue <
             period_avg_monthly_revenue
            THEN 'Below Period Average'

        ELSE 'At Period Average'

    END AS monthly_sales_performance

FROM period_metrics

ORDER BY
    CASE
        WHEN analysis_period = '2017 Full Year'
            THEN 1
        ELSE 2
    END,
    sales_year,
    month_number;