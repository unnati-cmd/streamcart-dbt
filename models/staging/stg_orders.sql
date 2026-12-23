-- WITH source_data AS (

--     SELECT
--         data,
--         _loaded_at,
--         _source
--     FROM {{ source('raw_streamcart', 'raw_orders') }}

-- ),

{{
    config(
        materialized='incremental',
        unique_key=['event_id', 'product_id'],
        incremental_strategy='merge'
    )
}}

WITH source_data AS (

    SELECT
        data,
        _loaded_at,
        _source

    FROM {{ source('raw_streamcart', 'raw_orders') }}

    WHERE 1 = 1

    {% if is_incremental() %}

        AND _loaded_at > (
            SELECT MAX(_loaded_at)
            FROM {{ this }}
        )

    {% endif %}

    {% if var('lookback_days', none) is not none %}

        AND _loaded_at >= DATEADD(
            'day',
            -{{ var('lookback_days') }},
            CURRENT_TIMESTAMP()
        )

    {% endif %}

),

deduplicated AS (

    SELECT
        data,
        _loaded_at,
        _source
    FROM source_data

    QUALIFY ROW_NUMBER() OVER (
        PARTITION BY data:event_id::VARCHAR
        ORDER BY _loaded_at DESC
    ) = 1

),

flattened AS (
    SELECT
        data:event_id::VARCHAR AS event_id,
        data:event_type::VARCHAR AS event_type,
        TRY_TO_TIMESTAMP_NTZ(
            data:occurred_at::VARCHAR,
            'DD/MM/YYYY HH24:MI:SS'
        ) AS occurred_at,
        data:customer:id::VARCHAR AS customer_id,
        
        -- data:customer:name::VARCHAR AS customer_name,
        -- data:customer:email::VARCHAR AS customer_email,

        {% if target.name == 'prod' %}

            data:customer:name::VARCHAR AS customer_name,
            data:customer:email::VARCHAR AS customer_email,

        {% else %}

            'Customer_' || data:customer:id::VARCHAR AS customer_name,
            MD5(data:customer:email::VARCHAR) AS customer_email,

        {% endif %}

        data:customer:phone::VARCHAR AS customer_phone,
        COALESCE(
            data:customer:tier::VARCHAR,
            'Standard'
        ) AS customer_tier,
        data:customer:address:city::VARCHAR AS city,
        data:customer:address:country::VARCHAR AS country,
        data:order:order_id::VARCHAR AS order_id,
        LOWER(
            TRIM(data:order:channel::VARCHAR)
        ) AS channel,
        TRY_TO_TIMESTAMP_NTZ(
            data:order:placed_at::VARCHAR
        ) AS placed_at,
        UPPER(
            data:order:currency::VARCHAR
        ) AS currency,

        item.value:product_id::VARCHAR AS product_id,

        item.value:qty::VARCHAR AS raw_quantity,

        item.value:unit_price::VARCHAR AS raw_unit_price,

        item.value:discount_pct::VARCHAR AS raw_discount_pct,

        data:order:payment:method::VARCHAR AS payment_method,

        -- data:order:payment:status::VARCHAR AS payment_status,

        CASE
            WHEN LOWER(TRIM(data:order:payment:status::VARCHAR))
                IN ('completed', 'success')
                THEN 'success'
            ELSE LOWER(TRIM(data:order:payment:status::VARCHAR))
        END AS payment_status,

        _loaded_at,

        _source

    FROM deduplicated,

    LATERAL FLATTEN(
        INPUT => data:order:items
    ) AS item

    -- WHERE COALESCE(
    --     data:metadata:is_test_event::BOOLEAN,
    --     FALSE
    -- ) = FALSE


    WHERE {{ standardise_boolean(
        'data:metadata:is_test_event'
    ) }} = FALSE
),

cleaned AS (

    SELECT

        event_id,
        event_type,
        occurred_at,
        customer_id,
        customer_name,
        customer_email,
        customer_phone,
        customer_tier,
        city,
        country,
        order_id,
        channel,
        placed_at,
        currency,
        product_id,

        COALESCE(
            TRY_TO_NUMBER(raw_quantity),
            1
        ) AS quantity,

        -- TRY_TO_DECIMAL(
        --     REPLACE(
        --         REPLACE(raw_unit_price, '$', ''),
        --         ',',
        --         ''
        --     ),
        --     18,
        --     2
        -- ) AS unit_price,
        
        {{ clean_amount('raw_unit_price') }} AS unit_price,

        LEAST(
            GREATEST(
                COALESCE(
                    TRY_TO_DECIMAL(raw_discount_pct, 5, 2),
                    0
                ),
                0
            ),
            60
        ) AS discount_pct,

        payment_method,
        payment_status,
        _loaded_at,
        _source

    FROM flattened

),

final AS (

    SELECT

        *,

        ROUND(
            quantity * unit_price,
            2
        ) AS gross_amount,

        -- ROUND(
        --     quantity * unit_price *
        --     (1 - discount_pct / 100),
        --     2
        -- ) AS net_amount

        ROUND(
            {{ safe_net_amount(
                'quantity * unit_price',
                'discount_pct'
            ) }},
            2
        ) AS net_amount

    FROM cleaned

)

SELECT
    *,
    CAST(placed_at AS DATE) AS order_date,
    currency AS currency_code
FROM final