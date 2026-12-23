{{ config(materialized='ephemeral') }}

WITH customer_summary AS (

    SELECT
        customer_id,
        MAX(customer_name) AS customer_name,
        MAX(customer_email) AS email,
        MAX(customer_phone) AS phone,
        MAX(customer_tier) AS customer_tier,
        MAX(city) AS city,
        MAX(country) AS country_code,

        COUNT(DISTINCT CASE
            WHEN payment_status = 'success'
            THEN order_id
        END) AS total_orders,

        ROUND(SUM(CASE
            WHEN payment_status = 'success'
            THEN gross_amount
            ELSE 0
        END), 2) AS total_gross_revenue,

        ROUND(SUM(CASE
            WHEN payment_status = 'success'
            THEN net_amount
            ELSE 0
        END), 2) AS total_net_revenue,

        DATEDIFF(
            'day',
            MAX(CAST(placed_at AS DATE)),
            CURRENT_DATE()
        ) AS days_since_last_order

    FROM {{ ref('int_orders_enriched') }}

    GROUP BY customer_id

),

final AS (

    SELECT
        *,

        ROUND(
            {{ dbt_utils.safe_divide(
                'total_net_revenue',
                'total_orders'
            ) }},
            2
        ) AS avg_order_value,

        CASE
            WHEN total_orders >= 10 THEN 'Platinum'
            WHEN total_orders >= 5 THEN 'Gold'
            WHEN total_orders >= 2 THEN 'Silver'
            ELSE 'Bronze'
        END AS customer_segment

    FROM customer_summary

)

SELECT *
FROM final