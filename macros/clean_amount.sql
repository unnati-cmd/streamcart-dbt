{% macro clean_amount(col) %}

    CAST(
        TRIM(
            REPLACE(
                REPLACE(
                    {{ col }}::VARCHAR,
                    '$',
                    ''
                ),
                ',',
                ''
            )
        ) AS DECIMAL(12,2)
    )

{% endmacro %}