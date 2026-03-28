# dbt Analytics Project

A dbt (Data Build Tool) project for transforming and modeling Amplitude event data into analytics-ready tables and views.

## Project Structure

```
dbt/
├── models/
│   ├── staging/          # Raw source transformations
│   │   └── stg_amplitude_events.sql
│   ├── core/             # Business logic & mappings
│   │   ├── amplitude_event_mapping_table.sql
│   │   └── amplitude_event_mapping_table.yml
│   └── marts/            # Analytics-ready views
│       ├── fct_amplitude_events_consolidated.sql
│       ├── vw_amplitude_event_summary.sql
│       └── vw_amplitude_unmapped_events.sql
├── seeds/
│   └── amplitude_event_mapping.csv   # Event mapping reference data
├── dbt_project.yml       # Project configuration
├── profiles.yml.example  # Connection profile template
└── requirements.txt      # Python dependencies
dataframe.py              # Utility script for data analysis
```

## Layers

| Layer | Schema | Materialization | Description |
|-------|--------|-----------------|-------------|
| Staging | `analytics_staging` | View | Raw Amplitude events cleaned and typed |
| Core | `analytics_core` | Table | Event mapping logic and business rules |
| Marts | `analytics_marts` | View | Analytics-ready aggregated views |

## Getting Started

### Prerequisites

- Python 3.8+
- dbt-core
- Access to a supported data warehouse (Snowflake, BigQuery, Redshift, etc.)

### Installation

```bash
cd dbt
pip install -r requirements.txt
```

### Configure your profile

Copy the example profile and fill in your warehouse credentials:

```bash
cp dbt/profiles.yml.example ~/.dbt/profiles.yml
```

Edit `~/.dbt/profiles.yml` with your connection details.

### Run the project

```bash
cd dbt

# Test connection
dbt debug

# Seed reference data
dbt seed

# Run all models
dbt run

# Run tests
dbt test
```

### Run specific layers

```bash
dbt run --select staging
dbt run --select core
dbt run --select marts
```

## Configuration

Key variables in `dbt_project.yml`:

| Variable | Default | Description |
|----------|---------|-------------|
| `amplitude_raw_table` | `raw.amplitude.events` | Source table for raw Amplitude events |
| `amplitude_project_ids` | `["123456"]` | Amplitude project IDs to include |

Update these in `dbt_project.yml` under the `vars` section to match your environment.

## Orchestration

An example [Prefect](https://www.prefect.io/) flow is included at `dbt/example_prefect_flow.py` for scheduling and orchestrating dbt runs.

## MCP Integration

This project includes a GitHub MCP server configuration (`.mcp.json`) for use with Claude Code. Requires a `GITHUB_PERSONAL_ACCESS_TOKEN` environment variable to be set.

## License

MIT
