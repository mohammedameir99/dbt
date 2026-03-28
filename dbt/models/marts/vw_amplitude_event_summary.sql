{{ config(
    materialized='view',
    tags=['amplitude', 'analytics', 'summary']
) }}

select
    mapped_event_name,
    event_category,
    normalized_event_type,
    date_trunc('day', event_timestamp) as event_date,
    country,
    device_type,
    count(distinct event_id) as event_count,
    count(distinct user_id) as unique_users,
    count(distinct session_id) as unique_sessions,
    min(event_timestamp) as first_event_at,
    max(event_timestamp) as last_event_at,
    sum(case when is_unmapped then 1 else 0 end) as unmapped_event_count,
    current_timestamp as summary_generated_at
from {{ ref('amplitude_event_mapping_table') }}
where dbt_loaded_at >= dateadd(day, -30, current_date)
group by
    mapped_event_name,
    event_category,
    normalized_event_type,
    date_trunc('day', event_timestamp),
    country,
    device_type
