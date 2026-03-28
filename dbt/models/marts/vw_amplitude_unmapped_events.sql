{{ config(
    materialized='view',
    tags=['amplitude', 'analytics', 'monitoring']
) }}

select
    amplitude_event_name,
    count(distinct event_id) as event_count,
    count(distinct user_id) as unique_users,
    min(event_timestamp) as first_seen_at,
    max(event_timestamp) as last_seen_at,
    current_timestamp as report_generated_at
from {{ ref('amplitude_event_mapping_table') }}
where is_unmapped = true
    and dbt_loaded_at >= dateadd(day, -30, current_date)
group by
    amplitude_event_name
order by event_count desc, last_seen_at desc
