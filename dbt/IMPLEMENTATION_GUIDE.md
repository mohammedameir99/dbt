# Amplitude Events Analytics - Implementation Guide

## Overview

This dbt project implements an Amplitude events mapping and consolidation layer for analytics teams, supporting both Redshift and Databricks.

**Acceptance Criteria Status:**
- ✅ Mapping table exists (`amplitude_event_mapping_table`)
- ✅ Downstream views created:
  - `fct_amplitude_events_consolidated` (fact table for analytics)
  - `vw_amplitude_event_summary` (event metrics/trends)
  - `vw_amplitude_unmapped_events` (monitoring unmapped events)
- ✅ Models deployable to both Redshift and Databricks

## What Was Built

### Project Structure

```
dbt/
├── models/
│   ├── staging/
│   │   └── stg_amplitude_events.sql          # Deduplicated raw events
│   ├── core/
│   │   ├── amplitude_event_mapping_table.sql # ⭐ Main mapping table
│   │   └── amplitude_event_mapping_table.yml # Tests and metadata
│   └── marts/
│       ├── fct_amplitude_events_consolidated.sql  # Analytics fact table
│       ├── vw_amplitude_event_summary.sql         # Daily metrics view
│       └── vw_amplitude_unmapped_events.sql       # Monitoring view
├── seeds/
│   └── amplitude_event_mapping.csv          # Event mapping reference
├── dbt_project.yml                          # Project configuration
├── profiles.yml.example                     # Connection templates
├── requirements.txt                         # Dependencies
├── README.md                                # Full documentation
├── example_prefect_flow.py                  # Orchestration example
└── IMPLEMENTATION_GUIDE.md                  # This file
```

### Models Breakdown

#### **Staging Layer** - `stg_amplitude_events`
- **Type:** View
- **Purpose:** Transform raw Amplitude events
- **Key Logic:**
  - Deduplicates events on `event_id + user_id + event_timestamp`
  - Filters to last 7 days
  - Cleans and standardizes column names
  - Adds `dbt_loaded_at` timestamp

#### **Core Layer** - `amplitude_event_mapping_table` ⭐
- **Type:** Table (materialized for performance)
- **Purpose:** Single source of truth for event consolidation
- **Key Features:**
  - Joins staging events with mapping seed CSV
  - Maps original Amplitude names → normalized names
  - Tracks unmapped events (for monitoring)
  - Includes event categories and descriptions
  - 7-day retention window
  - Indexes on: event_id (unique), user_id+timestamp, event names
- **Columns:**
  - Original fields: `event_id`, `user_id`, `device_id`, `session_id`, `event_timestamp`, etc.
  - Mapped fields: `mapped_event_name`, `event_category`, `normalized_event_type`
  - Quality flags: `is_mapped`, `is_unmapped`, `mapping_description`

#### **Marts Layer** - Analytics Views
1. **`fct_amplitude_events_consolidated`**
   - Facts table for analytics consumption
   - 30-day retention
   - All dimensions included (user, device, geography, event)
   - Ready for dashboards and reports

2. **`vw_amplitude_event_summary`**
   - Daily aggregated metrics
   - Grouped by: event name, category, date, country, device
   - Includes: event count, unique users, unique sessions
   - Use for trend analysis and dashboards

3. **`vw_amplitude_unmapped_events`**
   - Monitors new/unmapped events
   - Shows frequency and timeline
   - Ordered by count and recency
   - Daily export can feed into event mapping backlog

### Reference Data
- **`seeds/amplitude_event_mapping.csv`** - Event mapping definitions
  - 11 example mappings included
  - Columns: amplitude_event_name, mapped_event_name, event_category, event_type, description, is_active
  - Update this to match your actual Amplitude events

## Quick Start (5 steps)

### Step 1: Install dbt

```bash
# For both Redshift and Databricks support
pip install -r dbt/requirements.txt

# Or individually
pip install dbt-redshift dbt-databricks
```

### Step 2: Configure Connections

```bash
# Copy template and edit with your credentials
cp dbt/profiles.yml.example ~/.dbt/profiles.yml

# Edit ~/.dbt/profiles.yml:
# - Redshift: cluster endpoint, username, password
# - Databricks: workspace hostname, PAT token, warehouse path
```

### Step 3: Update Configuration

Edit `dbt/dbt_project.yml`:
```yaml
vars:
  amplitude_raw_table: "raw.amplitude.events"  # Your raw source table
  amplitude_project_ids: ["123456", "789012"]  # Your Amplitude project IDs
```

### Step 4: Customize Event Mapping

Edit `dbt/seeds/amplitude_event_mapping.csv`:
- Replace example events with your actual Amplitude events
- Define mappings, categories, and event types
- Set `is_active: true` for events in use

### Step 5: Deploy

```bash
cd dbt/

# Redshift
dbt seed --target redshift
dbt run --target redshift
dbt test --target redshift

# Databricks
dbt seed --target databricks
dbt run --target databricks
dbt test --target databricks
```

## Validation Checklist

After deployment, verify:

- [ ] `amplitude_event_mapping_table` exists in `analytics_core` schema
- [ ] `fct_amplitude_events_consolidated` view exists in `analytics_marts` schema
- [ ] `vw_amplitude_event_summary` view has 30+ days of data
- [ ] `vw_amplitude_unmapped_events` shows your unmapped events
- [ ] `dbt test` passes with no failures
- [ ] Row counts look reasonable (compare to raw table)
- [ ] Event timestamps are recent
- [ ] Mapped event names match your event catalog

### Test Queries

```sql
-- Check mapping table
select count(*), event_category, is_unmapped
from analytics_core.amplitude_event_mapping_table
group by event_category, is_unmapped;

-- Check summary metrics
select *
from analytics_marts.vw_amplitude_event_summary
where event_date >= current_date - 7
order by event_date desc, event_count desc;

-- Find unmapped events
select *
from analytics_marts.vw_amplitude_unmapped_events
order by event_count desc;
```

## Orchestration

### Option 1: Prefect (Recommended)

```bash
# Deploy example flow to Prefect Cloud
python dbt/example_prefect_flow.py
```

Then schedule in Prefect UI:
- Hourly: `amplitude_events_flow()`
- targets: `["redshift", "databricks"]`

### Option 2: Airflow

Create an Airflow DAG using `BashOperator`:

```python
dbt_run_task = BashOperator(
    task_id="dbt_run",
    bash_command="cd /path/to/dbt && dbt run --target redshift"
)
```

### Option 3: Manual

```bash
# Daily cron job
0 2 * * * cd /path/to/dbt && dbt run --target redshift --target databricks
```

## Data Contracts & Tests

All models include dbt tests:

```bash
dbt test
```

Includes:
- **Uniqueness:** event_id is unique
- **Not nulls:** event_id, user_id, event_timestamp, mapped_event_name
- **Valid values:** event_category in (engagement, commerce, system, other)
- **Referential integrity:** Mapped events exist in seed

## Performance Tuning

### Redshift
```sql
-- Create sort keys for fast queries
alter table analytics_core.amplitude_event_mapping_table
sortkey (event_timestamp, user_id);

-- Vacuum and analyze
vacuum analytics_core.amplitude_event_mapping_table;
analyze analytics_core.amplitude_event_mapping_table;
```

### Databricks
```sql
-- Enable optimization
optimize analytics_core.amplitude_event_mapping_table
where event_timestamp >= current_date - 7;

-- Create indexes (if using Pro/Premium)
create index idx_user_time on analytics_core.amplitude_event_mapping_table(user_id, event_timestamp);
```

## Troubleshooting

| Issue | Solution |
|-------|----------|
| `dbt debug` fails | Check profiles.yml credentials and warehouse connectivity |
| "Raw table not found" | Verify `amplitude_raw_table` var in dbt_project.yml |
| No mapped events | Check seeds are loaded: `dbt seed` |
| Tests failing | Check dbt test output; likely data quality issues in source |
| Slow queries | Add indexes, partition by date, reduce retention window |

## Next Steps

1. **Integrate with BI tool:**
   - Tableau: Create data source pointing to `fct_amplitude_events_consolidated`
   - Looker: Add views to LookML
   - Power BI: Import views as tables

2. **Set up alerting:**
   - Monitor `vw_amplitude_unmapped_events` daily
   - Alert if unmapped event count > threshold
   - Create Slack notification on test failures

3. **Scale retention:**
   - If raw table > 10M events/day, consider:
     - Increasing retention window incrementally
     - Adding incremental materialization strategy
     - Partitioning by date

4. **Expand mappings:**
   - Add custom event properties to views
   - Create user segment tables
   - Add cohort definitions

## Support & Maintenance

**Mapping table maintenance:**
- Weekly: Review `vw_amplitude_unmapped_events` for new events
- Monthly: Update `amplitude_event_mapping.csv` with new mappings
- Quarterly: Review retention windows and performance

**Contact:** Analytics team lead or data engineering team

---

**Built with:** dbt 1.7+
**Supports:** Redshift, Databricks
**Created:** 2026-03-24
