{% snapshot customer_tier_snapshot %}

{{
    config(
        target_schema='snapshots',
        unique_key='customer_id',
        strategy='timestamp',
        updated_at='_loaded_at'
    )
}}

SELECT
    data:customer:id::VARCHAR AS customer_id,

    COALESCE(
        data:customer:tier::VARCHAR,
        'Standard'
    ) AS customer_tier,

    data:customer:address:city::VARCHAR AS city,

    _loaded_at

FROM {{ source('raw_streamcart', 'raw_orders') }}

WHERE data:customer:id IS NOT NULL

QUALIFY ROW_NUMBER() OVER (
    PARTITION BY data:customer:id::VARCHAR
    ORDER BY _loaded_at DESC,
             data:event_id::VARCHAR DESC
) = 1

{% endsnapshot %}