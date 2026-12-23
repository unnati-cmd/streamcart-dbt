SELECT

    {{ dbt_utils.star(
        from=ref('stg_orders'),
        except=['_loaded_at', '_source']
    ) }}

FROM {{ ref('stg_orders') }}