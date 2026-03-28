{{ config(
    materialized='view',
    tags=['amplitude', 'analytics', 'fact']
) }}

select
    event_id,
    user_id,
    device_id,
    session_id,
    mapped_event_name,
    event_category,
    normalized_event_type,
    event_timestamp,
    country,
    city,
    device_type,
    os_name,
    os_version,
    app_version,
    event_properties,
    user_properties,
    is_mapped,
    mapping_description,
    dbt_loaded_at
from {{ ref('amplitude_event_mapping_table') }}
where dbt_loaded_at >= dateadd(day, -30, current_date)
order by event_timestamp desc
