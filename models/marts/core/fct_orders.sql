
{{
    config(
        materialized='incremental',
        unique_key='order_line_key',
        incremental_strategy='merge',
        on_schema_change='sync_all_columns',
        cluster_by=['order_date'],
        post_hook=[
            "SELECT SYSTEM$CLUSTERING_INFORMATION('{{ this }}')",
            "{% if target.name == 'prod' %} GRANT SELECT ON TABLE {{ this }} TO ROLE prod_reader {% else %} SELECT 1 {% endif %}"
        ]
    )
}}

WITH orders AS (

    SELECT
        {{ dbt_utils.star(
            from=ref('stg_orders'),
            relation_alias='e',
            except=['_source']
        ) }},

        e.product_name,
        e.category,
        e.sub_category,
        e.brand,
        e.margin_pct,
        e.is_low_stock,
        e.is_discounted

    FROM {{ ref('int_orders_enriched') }} e

),

channels AS (

    SELECT
        channel_code,
        channel_label,
        channel_group

    FROM {{ ref('channel_mapping') }}

),

final AS (

    SELECT

        {{ dbt_utils.generate_surrogate_key([
            'o.order_id',
            'o.product_id'
        ]) }} AS order_line_key,

        o.event_id,
        o.order_id,
        o.customer_id,
        o.product_id,

        CAST(o.placed_at AS DATE) AS order_date,

        o.channel,

        c.channel_label,
        c.channel_group,

        o.currency AS currency_code,
        o.payment_method,
        o.payment_status,
        o.quantity,
        o.unit_price,
        o.discount_pct,
        o.gross_amount,
        o.net_amount,

        o.customer_name,
        o.customer_tier,
        o.city,

        o.product_name,
        o.category,
        o.sub_category,
        o.brand,
        o.margin_pct,
        o.is_low_stock,

        o.is_discounted,
        o._loaded_at,

        ROUND(
            {{ dbt_utils.safe_divide(
                'o.net_amount',
                'o.quantity'
            ) }},
            2
        ) AS net_unit_price

        {% if var('show_margin', false) %}

        , o.margin_pct * (
            1 - COALESCE(o.discount_pct, 0) / 100
        ) AS effective_margin_pct

        {% endif %}

    FROM orders o

    LEFT JOIN channels c
        ON o.channel = c.channel_code

)

SELECT *
FROM final

{% if is_incremental() %}

WHERE order_date > (
    SELECT MAX(order_date)
    FROM {{ this }}
)

{% endif %}