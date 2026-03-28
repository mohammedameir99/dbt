{{ config(
    materialized='view',
    tags=['amplitude', 'staging']
) }}

with raw_events as (
    select
        event_id,
        user_id,
        device_id,
        session_id,
        event_type,
        event_properties,
        user_properties,
        timestamp as event_timestamp,
        country,
        city,
        device_type,
        os_name,
        os_version,
        app_version,
        amplitude_event_name,
        inserted_at,
        _dbt_batched_at
    from {{ var('amplitude_raw_table') }}
    where _dbt_batched_at >= dateadd(day, -7, current_date)
        and amplitude_event_name is not null
),

deduped as (
    select
        *,
        row_number() over (
            partition by event_id, user_id, event_timestamp
            order by inserted_at desc
        ) as rn
    from raw_events
)

select
    event_id,
    user_id,
    device_id,
    session_id,
    event_type,
    event_properties,
    user_properties,
    event_timestamp,
    country,
    city,
    device_type,
    os_name,
    os_version,
    app_version,
    amplitude_event_name,
    inserted_at,
    current_timestamp as dbt_loaded_at
from deduped
where rn = 1
