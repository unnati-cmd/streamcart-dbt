{{ config(materialized='table') }}

WITH orders AS (

    SELECT *
    FROM {{ ref('fct_orders') }}

),

channel_metrics AS (

    SELECT
        order_date,
        channel,

        COUNT(DISTINCT order_id)
            AS total_orders,

        COUNT(DISTINCT CASE
            WHEN payment_status = 'success'
            THEN order_id
        END) AS successful_orders,

        COUNT(DISTINCT CASE
            WHEN payment_status = 'failed'
            THEN order_id
        END) AS cancelled_orders,

        ROUND(SUM(CASE
            WHEN payment_status = 'success'
            THEN gross_amount
            ELSE 0
        END), 2) AS total_gross_revenue,

        ROUND(SUM(CASE
            WHEN payment_status = 'success'
            THEN net_amount
            ELSE 0
        END), 2) AS total_net_revenue

    FROM orders

    GROUP BY order_date, channel

),

distinct_orders AS (

    SELECT DISTINCT
        order_date,
        channel,
        order_id,
        payment_method

    FROM orders

),

payment_summary AS (

    SELECT
        order_date,
        channel,

        MODE(payment_method)
            AS most_used_payment_method

    FROM distinct_orders

    GROUP BY order_date, channel

),

channel_pivot AS (

    SELECT
        order_date,

        {{ dbt_utils.pivot(
            column='channel',
            values=[
                'mobile_app',
                'web',
                'partner_api'
            ],
            agg='sum',
            then_value='net_amount',
            else_value='0',
            suffix='_revenue'
        ) }}

    FROM orders

    WHERE payment_status = 'success'

    GROUP BY order_date

)

SELECT
    m.order_date,
    m.channel,
    m.total_orders,
    m.successful_orders,
    m.cancelled_orders,

    ROUND(
        {{ dbt_utils.safe_divide(
            'm.successful_orders',
            'm.total_orders'
        ) }} * 100,
        2
    ) AS success_rate_pct,

    m.total_gross_revenue,
    m.total_net_revenue,

    ROUND(
        {{ dbt_utils.safe_divide(
            'm.total_net_revenue',
            'm.successful_orders'
        ) }},
        2
    ) AS avg_order_value,

    p.most_used_payment_method,

    COALESCE(cp."mobile_app_revenue", 0)
        AS mobile_app_revenue,

    COALESCE(cp."web_revenue", 0)
        AS web_revenue,

    COALESCE(cp."partner_api_revenue", 0)
        AS partner_api_revenue

FROM channel_metrics m

LEFT JOIN payment_summary p
    ON m.order_date = p.order_date
    AND m.channel = p.channel

LEFT JOIN channel_pivot cp
    ON m.order_date = cp.order_date