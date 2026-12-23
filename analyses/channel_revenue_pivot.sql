SELECT
    currency,

    {{ dbt_utils.pivot(
        column='channel',
        values=[
            'mobile_app',
            'web',
            'partner_api'
        ],
        agg='sum',
        then_value='net_amount',
        else_value='0',
        suffix='_revenue'
    ) }}

FROM {{ ref('stg_orders') }}

GROUP BY currency