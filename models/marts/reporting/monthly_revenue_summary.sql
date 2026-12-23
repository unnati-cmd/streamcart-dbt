{{ config(materialized='table') }}

WITH successful_orders AS (

    SELECT
        *,
        YEAR(order_date) AS order_year,
        MONTH(order_date) AS order_month

    FROM {{ ref('fct_orders') }}

    WHERE payment_status = 'success'

),

monthly_metrics AS (

    SELECT
        order_year,
        order_month,

        COUNT(DISTINCT order_id) AS total_orders,

        ROUND(SUM(gross_amount), 2)
            AS total_gross_revenue,

        ROUND(SUM(net_amount), 2)
            AS total_net_revenue,

        ROUND(SUM(gross_amount - net_amount), 2)
            AS total_discount_given,

        ROUND(AVG(discount_pct), 2)
            AS avg_discount_pct

    FROM successful_orders

    GROUP BY order_year, order_month

),

category_rank AS (

    SELECT
        order_year,
        order_month,
        category,

        FIRST_VALUE(category) OVER (
            PARTITION BY order_year, order_month
            ORDER BY SUM(net_amount) DESC, category
        ) AS top_category

    FROM successful_orders

    GROUP BY order_year, order_month, category

),

top_categories AS (

    SELECT DISTINCT
        order_year,
        order_month,
        top_category

    FROM category_rank

),

channel_rank AS (

    SELECT
        order_year,
        order_month,
        channel,

        FIRST_VALUE(channel) OVER (
            PARTITION BY order_year, order_month
            ORDER BY COUNT(DISTINCT order_id) DESC,
                     channel
        ) AS top_channel

    FROM successful_orders

    GROUP BY order_year, order_month, channel

),

top_channels AS (

    SELECT DISTINCT
        order_year,
        order_month,
        top_channel

    FROM channel_rank

)

SELECT
    m.order_year,
    m.order_month,
    m.total_orders,
    m.total_gross_revenue,
    m.total_net_revenue,
    m.total_discount_given,
    m.avg_discount_pct,
    c.top_category,
    ch.top_channel

FROM monthly_metrics m

LEFT JOIN top_categories c
    ON m.order_year = c.order_year
    AND m.order_month = c.order_month

LEFT JOIN top_channels ch
    ON m.order_year = ch.order_year
    AND m.order_month = ch.order_month