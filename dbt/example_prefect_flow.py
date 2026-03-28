"""
Example Prefect flow for orchestrating Amplitude events dbt project.

This flow:
1. Seeds the event mapping reference data
2. Runs dbt models across Redshift and Databricks
3. Tests data quality
4. Notifies on completion

To use:
1. Update variables at the top
2. Deploy to Prefect Cloud
3. Run via UI or API
"""

from datetime import datetime
from prefect import flow, task
from prefect.utilities.asyncutils import run_sync_in_new_loop
import subprocess
from typing import Dict, List


DBT_PROJECT_PATH = "/path/to/dbt/project"
DBT_PROFILES = {
    "redshift": {"target": "redshift", "profile": "analytics"},
    "databricks": {"target": "databricks", "profile": "analytics"},
}


@task(retries=2, retry_delay_seconds=30)
def run_dbt_seed(profile: str, target: str) -> Dict:
    """Load event mapping seed data into warehouse."""
    cmd = [
        "dbt",
        "seed",
        "--project-dir",
        DBT_PROJECT_PATH,
        "--profile",
        profile,
        "--target",
        target,
        "--select",
        "amplitude_event_mapping",
    ]
    result = subprocess.run(cmd, capture_output=True, text=True)
    if result.returncode != 0:
        raise Exception(f"dbt seed failed: {result.stderr}")
    return {"status": "success", "target": target}


@task(retries=2, retry_delay_seconds=60)
def run_dbt_models(profile: str, target: str) -> Dict:
    """Execute dbt models for Amplitude events."""
    cmd = [
        "dbt",
        "run",
        "--project-dir",
        DBT_PROJECT_PATH,
        "--profile",
        profile,
        "--target",
        target,
        "--select",
        "staging,core,marts",
    ]
    result = subprocess.run(cmd, capture_output=True, text=True)
    if result.returncode != 0:
        raise Exception(f"dbt run failed: {result.stderr}")
    return {"status": "success", "target": target}


@task(retries=1, retry_delay_seconds=30)
def run_dbt_tests(profile: str, target: str) -> Dict:
    """Run dbt data quality tests."""
    cmd = [
        "dbt",
        "test",
        "--project-dir",
        DBT_PROJECT_PATH,
        "--profile",
        profile,
        "--target",
        target,
    ]
    result = subprocess.run(cmd, capture_output=True, text=True)
    if result.returncode != 0:
        # Tests failed but don't block the flow - alert instead
        return {"status": "warning", "target": target, "errors": result.stderr}
    return {"status": "success", "target": target}


@task
def generate_dbt_docs(profile: str, target: str) -> Dict:
    """Generate dbt documentation."""
    cmd = [
        "dbt",
        "docs",
        "generate",
        "--project-dir",
        DBT_PROJECT_PATH,
        "--profile",
        profile,
        "--target",
        target,
    ]
    result = subprocess.run(cmd, capture_output=True, text=True)
    if result.returncode != 0:
        return {"status": "warning", "message": "Failed to generate docs"}
    return {"status": "success", "message": "Docs generated"}


@task
def notify_completion(results: List[Dict]) -> None:
    """Send completion notification to team."""
    print(f"Amplitude events dbt flow completed at {datetime.now()}")
    print(f"Results: {results}")
    # TODO: Integrate with Slack or email notification
    # Send results to analytics team


@flow(name="amplitude-events-analytics")
def amplitude_events_flow(targets: List[str] = ["redshift", "databricks"]):
    """
    Orchestrate Amplitude events mapping and consolidation across warehouses.

    Args:
        targets: List of dbt targets to run against (redshift, databricks)
    """
    print(f"Starting Amplitude events analytics flow for targets: {targets}")

    all_results = []

    for target in targets:
        profile = DBT_PROFILES[target]["profile"]

        # 1. Load reference data
        seed_result = run_dbt_seed(profile, target)
        all_results.append({"stage": "seed", **seed_result})

        # 2. Run transformations
        run_result = run_dbt_models(profile, target)
        all_results.append({"stage": "run", **run_result})

        # 3. Test data quality
        test_result = run_dbt_tests(profile, target)
        all_results.append({"stage": "test", **test_result})

    # 4. Generate docs
    docs_result = generate_dbt_docs("analytics", targets[0])
    all_results.append({"stage": "docs", **docs_result})

    # 5. Notify
    notify_completion(all_results)

    return all_results


if __name__ == "__main__":
    # Run locally for testing
    amplitude_events_flow()
