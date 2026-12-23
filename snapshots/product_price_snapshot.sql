{% snapshot product_price_snapshot %}

{{
    config(
        target_schema='snapshots',
        unique_key='product_id',
        strategy='check',
        check_cols=['list_price', 'is_available']
    )
}}

SELECT
    data:product_id::VARCHAR AS product_id,

    data:product_name::VARCHAR AS product_name,

    TRY_TO_DECIMAL(
        data:pricing:price::VARCHAR,
        18, 2
    ) AS list_price,

    {{ standardise_boolean(
        'data:is_active'
    ) }} AS is_available

FROM {{ source('raw_streamcart', 'raw_products') }}

WHERE data:product_id IS NOT NULL

QUALIFY ROW_NUMBER() OVER (
    PARTITION BY data:product_id::VARCHAR
    ORDER BY _loaded_at DESC
) = 1

{% endsnapshot %}