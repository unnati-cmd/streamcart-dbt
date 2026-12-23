{{ config(materialized='table') }}

WITH customers AS (

    SELECT *
    FROM {{ ref('int_customer_summary') }}

),

countries AS (

    SELECT
        country_code,
        country_name,
        region,
        currency_default

    FROM {{ ref('country_config') }}

)

SELECT
    c.customer_id,
    c.customer_name,
    c.email,
    c.phone,
    c.customer_tier,
    c.city,
    c.country_code,

    cc.country_name,
    cc.region,
    cc.currency_default,

    c.total_orders,
    c.total_gross_revenue,
    c.total_net_revenue,

    ROUND(
        {{ dbt_utils.safe_divide(
            'c.total_net_revenue',
            'c.total_orders'
        ) }},
        2
    ) AS avg_order_value,

    c.customer_segment,
    c.days_since_last_order

FROM customers c

LEFT JOIN countries cc
    ON c.country_code = cc.country_code