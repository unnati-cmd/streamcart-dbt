{% macro parse_date_flexible(col, fmt1, fmt2) %}

    CASE

        WHEN {{ col }}::VARCHAR LIKE '__/__/____'

        THEN TO_DATE(
            {{ col }}::VARCHAR,
            '{{ fmt1 }}'
        )

        ELSE TO_DATE(
            {{ col }}::VARCHAR,
            '{{ fmt2 }}'
        )

    END

{% endmacro %}