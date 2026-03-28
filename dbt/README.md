# Amplitude Events Analytics dbt Project

This dbt project consolidates Amplitude events data across Redshift and Databricks warehouses, providing a normalized mapping table and analytics-ready views for the analytics team.

## Project Structure

```
dbt/
├── models/
│   ├── staging/          # Raw event transformations
│   │   └── stg_amplitude_events.sql
│   ├── core/             # Mapping table and core logic
│   │   ├── amplitude_event_mapping_table.sql
│   │   └── amplitude_event_mapping_table.yml
│   └── marts/            # Analytics views
│       ├── fct_amplitude_events_consolidated.sql
│       ├── vw_amplitude_event_summary.sql
│       └── vw_amplitude_unmapped_events.sql
├── seeds/
│   └── amplitude_event_mapping.csv  # Event mapping reference data
├── dbt_project.yml       # Project configuration
├── profiles.yml.example  # Database connection template
└── README.md            # This file
```

## Getting Started

### 1. Install dbt

For Redshift:
```bash
pip install dbt-redshift
```

For Databricks:
```bash
pip install dbt-databricks
```

For both:
```bash
pip install dbt-redshift dbt-databricks
```

### 2. Set up Profiles

Copy `profiles.yml.example` to `~/.dbt/profiles.yml` and fill in your credentials:

```bash
cp profiles.yml.example ~/.dbt/profiles.yml
# Edit ~/.dbt/profiles.yml with your actual connection details
```

**For Redshift:**
- Host: Redshift cluster endpoint
- Database: Target database name
- Schema: Target schema (e.g., `analytics_core`)
- User/Password or IAM auth

**For Databricks:**
- Workspace hostname (e.g., `dbc-abc123.cloud.databricks.com`)
- SQL Warehouse HTTP path
- Personal Access Token
- Catalog (Unity Catalog) and schema

### 3. Configure Variables

Update `dbt_project.yml` with your Amplitude data location:

```yaml
vars:
  amplitude_raw_table: "raw.amplitude.events"  # Your raw events table
  amplitude_project_ids: ["123456"]            # Your Amplitude project IDs
```

### 4. Load Mapping Seeds

The `amplitude_event_mapping.csv` seed defines how to normalize Amplitude event names. Update it with your actual event mappings:

```bash
dbt seed --profile analytics --target redshift  # or databricks
```

### 5. Run Models

Execute the full dbt DAG:

```bash
# Run all models
dbt run --profile analytics --target redshift

# Run specific model
dbt run -s amplitude_event_mapping_table --profile analytics --target redshift

# Run specific selection
dbt run -s staging --profile analytics --target redshift
```

## Models Overview

### Staging Layer (`staging/`)

**`stg_amplitude_events`** (View)
- Deduplicates raw Amplitude events
- Applies basic transformations
- Filters to last 7 days
- Output: Clean, deduplicated events ready for mapping

### Core Layer (`core/`)

**`amplitude_event_mapping_table`** (Table)
- **Purpose:** Single source of truth for event consolidation
- **Key Features:**
  - Joins staging events with mapping reference data
  - Maps original Amplitude event names to normalized names
  - Tracks unmapped events for monitoring
  - Includes event categories and metadata
  - Materialized as a **table** for performance
- **Retention:** 7 days of processed data
- **Indexes:** Event ID (unique), user_id + timestamp, event names

### Marts Layer (`marts/`)

**`fct_amplitude_events_consolidated`** (View)
- Analytics-ready fact table of consolidated events
- 30-day retention
- Includes all dimensions: user, device, geography, event metadata

**`vw_amplitude_event_summary`** (View)
- Daily aggregated event metrics
- Grouped by: event name, category, country, device type
- Includes event counts, unique users, unique sessions
- Helpful for dashboards and trend analysis

**`vw_amplitude_unmapped_events`** (View)
- Monitoring view for events without mapping definitions
- Shows unmapped event frequency and timeline
- Use to identify new events requiring mapping
- Ordered by frequency and recency

## Data Quality

All models include dbt tests:

```bash
dbt test --profile analytics --target redshift
```

Tests include:
- Uniqueness of `event_id`
- Not null checks on key columns
- Valid values for `event_category`
- Event timestamp validity

## Common Tasks

### Add a New Event Mapping

1. Edit `seeds/amplitude_event_mapping.csv`
2. Add row with:
   - `amplitude_event_name`: Original Amplitude event name
   - `mapped_event_name`: Normalized name for analytics
   - `event_category`: Category (engagement, commerce, system, other)
   - `event_type`: Type (conversion, interaction, error)
   - `is_active`: true for active mappings
3. Run seed: `dbt seed --select amplitude_event_mapping`
4. Re-run core model: `dbt run -s amplitude_event_mapping_table`

### Check Unmapped Events

```bash
dbt run -s vw_amplitude_unmapped_events
```

Then query the view in your warehouse to see new events that need mapping.

### Monitor Event Quality

```bash
dbt run -s vw_amplitude_event_summary
```

Use this to track event volumes over time by category and device.

### Generate Documentation

```bash
dbt docs generate --profile analytics --target redshift
dbt docs serve
```

## Environment-Specific Runs

Switch targets without changing code:

```bash
# Redshift
dbt run --target redshift

# Databricks
dbt run --target databricks
```

Use in CI/CD to run against multiple warehouses.

## Troubleshooting

### Connection Issues

Test connection:
```bash
dbt debug --profile analytics --target redshift
```

### Missing Raw Events

Verify `amplitude_raw_table` variable in `dbt_project.yml` matches your actual source table.

### Performance

The mapping table is materialized as a table (not ephemeral) for better performance:
- Initial build: ~30s (depends on data volume)
- Incremental updates: ~5s (7-day window)

For larger datasets, consider incremental materialization with `unique_id` merge strategy.

## Next Steps

1. ✅ Set up dbt profiles for Redshift and Databricks
2. ✅ Update `amplitude_raw_table` variable with your source
3. ✅ Customize `seeds/amplitude_event_mapping.csv` with real mappings
4. ✅ Run `dbt seed && dbt run && dbt test`
5. ✅ Validate outputs in both warehouses
6. ✅ Set up Airflow/Prefect scheduling for hourly/daily runs
7. ✅ Share view links with analytics team

## Support

For issues or questions:
- Check dbt logs: `dbt run --debug`
- Review dbt documentation: https://docs.getdbt.com/
- Check model YAML: `amplitude_event_mapping_table.yml`
