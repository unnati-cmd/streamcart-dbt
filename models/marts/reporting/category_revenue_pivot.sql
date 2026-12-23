{{ config(materialized='table') }}

{% set categories = [
    'Electronics',
    'Apparel',
    'Home Goods'
] %}

WITH customer_orders AS (

    SELECT
        o.customer_id,
        o.net_amount,

        CASE
            WHEN p.category = 'Clothing'
                THEN 'Apparel'

            WHEN p.category = 'Home & Kitchen'
                THEN 'Home Goods'

            ELSE p.category
        END AS category

    FROM {{ ref('stg_orders') }} o

    INNER JOIN {{ ref('stg_products') }} p
        ON o.product_id = p.product_id

)

SELECT
    customer_id,

    {% for cat in categories %}

        SUM(
            CASE
                WHEN category = '{{ cat }}'
                THEN net_amount
                ELSE 0
            END
        ) AS {{ cat | lower | replace(' ', '_') }}_revenue

        {% if not loop.last %},{% endif %}

    {% endfor %}

FROM customer_orders

GROUP BY customer_id