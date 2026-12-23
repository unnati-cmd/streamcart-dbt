WITH source_data AS (

    SELECT
        data,
        _loaded_at
    FROM {{ source('raw_streamcart', 'raw_products') }}

),

deduplicated AS (

    SELECT
        data,
        _loaded_at
    FROM source_data

    QUALIFY ROW_NUMBER() OVER (
        PARTITION BY data:product_id::VARCHAR
        ORDER BY _loaded_at DESC
    ) = 1

),

extracted AS (

    SELECT
        data:product_id::VARCHAR AS product_id,

        COALESCE(
            data:name::VARCHAR,
            data:product_name::VARCHAR
        ) AS product_name,

        CASE INITCAP(TRIM(data:category::VARCHAR))
            WHEN 'Clothing' THEN 'Apparel'
            WHEN 'Home & Kitchen' THEN 'Home Goods'
            ELSE INITCAP(TRIM(data:category::VARCHAR))
        END AS category,

        COALESCE(
            data:sub_category::VARCHAR,
            REGEXP_REPLACE(
                data:product_name::VARCHAR,
                ' [0-9]+$',
                ''
            )
        ) AS sub_category,

        data:brand::VARCHAR AS brand,

        {{ standardise_boolean(
            "COALESCE(data:is_available::VARCHAR,
                      data:is_active::VARCHAR)"
        ) }} AS is_available,

        data:tags::ARRAY AS tags,

        TRY_TO_DECIMAL(
            COALESCE(
                data:specs:weight_kg::VARCHAR,
                data:specifications:weight::VARCHAR
            ),
            10, 2
        ) AS weight_kg,

        TRY_TO_NUMBER(
            data:specs:warranty_yr::VARCHAR
        ) AS warranty_years,

        TRY_TO_DECIMAL(
            data:pricing:cost_price::VARCHAR,
            18, 2
        ) AS cost_price,

        TRY_TO_DECIMAL(
            COALESCE(
                data:pricing:list_price::VARCHAR,
                data:pricing:price::VARCHAR
            ),
            18, 2
        ) AS list_price,

        TRY_TO_NUMBER(
            COALESCE(
                data:stock:qty_on_hand::VARCHAR,
                data:stock:quantity::VARCHAR
            )
        ) AS qty_on_hand,

        TRY_TO_NUMBER(
            data:stock:reorder_lvl::VARCHAR
        ) AS reorder_level,

        UPPER(
            data:stock:warehouse::VARCHAR
        ) AS warehouse_code

    FROM deduplicated

),

final AS (

    SELECT
        *,

        ROUND(
            (list_price - cost_price)
            / NULLIF(list_price, 0) * 100,
            2
        ) AS margin_pct,

        CASE
            WHEN qty_on_hand IS NULL
                OR reorder_level IS NULL
                THEN NULL
            WHEN qty_on_hand < reorder_level
                THEN TRUE
            ELSE FALSE
        END AS is_low_stock

    FROM extracted

)

SELECT *
FROM final