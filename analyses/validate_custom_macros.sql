SELECT

    {{ clean_amount("'$1,250.50'") }}
        AS cleaned_amount,

    {{ standardise_boolean("'YES'") }}
        AS standardised_boolean,

    {{ parse_date_flexible(
        "'18/12/2026'",
        'DD/MM/YYYY',
        'YYYY-MM-DD'
    ) }} AS parsed_date_1,

    {{ parse_date_flexible(
        "'2026-12-18'",
        'DD/MM/YYYY',
        'YYYY-MM-DD'
    ) }} AS parsed_date_2,

    {{ generate_row_key(
        ["'ORD00001'", "'PROD00025'"]
    ) }} AS row_key,

    {{ safe_net_amount('1000', '20') }}
        AS net_amount,

    {{ safe_net_amount('1000', 'NULL') }}
        AS net_amount_null_discount