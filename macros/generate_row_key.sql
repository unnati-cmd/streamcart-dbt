{% macro generate_row_key(cols_list) %}

    MD5(

        {% for col in cols_list %}

            COALESCE(
                CAST({{ col }} AS VARCHAR),
                '__NULL__'
            )

            {% if not loop.last %}
                || '|' ||
            {% endif %}

        {% endfor %}

    )

{% endmacro %}