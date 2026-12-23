{% macro standardise_boolean(col) %}

    CASE
        WHEN LOWER(TRIM({{ col }}::VARCHAR))
            IN ('true', '1', 'yes', 'y')
        THEN TRUE
        ELSE FALSE
    END

{% endmacro %}