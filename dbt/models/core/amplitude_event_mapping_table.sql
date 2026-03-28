{{ config(
    materialized='table',
    tags=['amplitude', 'core'],
    indexes=[
        {'columns': ['event_id'], 'unique': true},
        {'columns': ['user_id', 'event_timestamp']},
        {'columns': ['amplitude_event_name']},
        {'columns': ['mapped_event_name']},
    ]
) }}

with staging as (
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
        dbt_loaded_at
    from {{ ref('stg_amplitude_events') }}
),

mapping_seed as (
    select
        amplitude_event_name,
        mapped_event_name,
        event_category,
        event_type as mapping_event_type,
        description,
        is_active
    from {{ ref('amplitude_event_mapping') }}
),

joined as (
    select
        s.event_id,
        s.user_id,
        s.device_id,
        s.session_id,
        s.event_type,
        s.event_properties,
        s.user_properties,
        s.event_timestamp,
        s.country,
        s.city,
        s.device_type,
        s.os_name,
        s.os_version,
        s.app_version,
        s.amplitude_event_name,
        coalesce(m.mapped_event_name, s.amplitude_event_name) as mapped_event_name,
        coalesce(m.event_category, 'other') as event_category,
        coalesce(m.mapping_event_type, s.event_type) as normalized_event_type,
        m.description as mapping_description,
        coalesce(m.is_active, true) as is_mapped,
        s.inserted_at,
        s.dbt_loaded_at,
        current_timestamp as mapped_at,
        case
            when m.mapped_event_name is null then true
            else false
        end as is_unmapped
    from staging s
    left join mapping_seed m
        on s.amplitude_event_name = m.amplitude_event_name
)

select
    *
from joined
where dbt_loaded_at >= dateadd(day, -7, current_date)
