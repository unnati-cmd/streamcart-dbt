{{ config(materialized='table') }}

WITH product_sales AS (

    SELECT
        product_id,

        SUM(CASE
            WHEN payment_status = 'success'
            THEN quantity
            ELSE 0
        END) AS total_units_sold,

        ROUND(SUM(CASE
            WHEN payment_status = 'success'
            THEN net_amount
            ELSE 0
        END), 2) AS total_net_revenue,

        ROUND(AVG(discount_pct), 2)
            AS avg_discount_pct

    FROM {{ ref('fct_orders') }}

    GROUP BY product_id

),

products AS (

    SELECT *
    FROM {{ ref('stg_products') }}

),

enriched AS (

    SELECT
        p.product_id,
        p.product_name,
        p.category,
        p.sub_category,
        p.brand,
        p.margin_pct,
        p.is_low_stock,

        COALESCE(s.total_units_sold, 0)
            AS total_units_sold,

        COALESCE(s.total_net_revenue, 0)
            AS total_net_revenue,

        s.avg_discount_pct,

        p.qty_on_hand,
        p.reorder_level,
        p.warehouse_code

    FROM products p

    LEFT JOIN product_sales s
        ON p.product_id = s.product_id

)

SELECT
    *,

    RANK() OVER (
        PARTITION BY category
        ORDER BY total_net_revenue DESC
    ) AS revenue_rank

FROM enriched