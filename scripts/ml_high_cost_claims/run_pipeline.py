"""
Run the high-cost claim model pipeline end to end.

This module loads the SQL modelling view, builds features, trains candidate
models, compares them, scores the holdout batch, and exports portfolio evidence
outputs.
"""

from __future__ import annotations

from pathlib import Path

from scripts.ml_high_cost_claims.compare_models import (
    add_model_ranking,
    compare_trained_models,
    identify_metric_leader,
)
from scripts.ml_high_cost_claims.data_loader import load_validated_model_dataset
from scripts.ml_high_cost_claims.evaluate import score_records
from scripts.ml_high_cost_claims.export_outputs import export_standard_outputs
from scripts.ml_high_cost_claims.feature_engineering import split_dataset_parts
from scripts.ml_high_cost_claims.train import (
    create_train_test_split,
    train_candidate_models,
)


def find_trained_result_by_name(
    trained_results,
    model_name: str,
):
    """
    Return the trained result matching a model name.
    """
    for result in trained_results:
        if result.model_name == model_name:
            return result

    raise ValueError(f"Model '{model_name}' was not found in trained results.")


def run_high_cost_claim_pipeline() -> dict[str, Path]:
    """
    Run the high-cost claim modelling workflow end to end.

    Returns a dictionary of exported evidence file paths.
    """
    dataset = load_validated_model_dataset()
    X, y, profile = split_dataset_parts(dataset)

    (
        X_train,
        X_test,
        y_train,
        y_test,
        profile_train,
        profile_test,
    ) = create_train_test_split(
        X=X,
        y=y,
        profile=profile,
    )

    trained_results = train_candidate_models(
        X_train=X_train,
        y_train=y_train,
    )

    comparison = compare_trained_models(
        trained_results=trained_results,
        X_test=X_test,
        y_test=y_test,
    )

    ranked_comparison = add_model_ranking(comparison)
    metric_leader_name = identify_metric_leader(ranked_comparison)

    metric_leader_result = find_trained_result_by_name(
        trained_results=trained_results,
        model_name=metric_leader_name,
    )

    scored_records = score_records(
        fitted_model=metric_leader_result.best_estimator,
        X=X_test,
        profile=profile_test,
    )

    exported_paths = export_standard_outputs(
        comparison=ranked_comparison,
        metric_leader_name=metric_leader_name,
        trained_results=trained_results,
        scored_records=scored_records,
        y_train=y_train,
        y_test=y_test,
        profile_train=profile_train,
        profile_test=profile_test,
    )

    return exported_paths


def print_pipeline_summary(exported_paths: dict[str, Path]) -> None:
    """
    Print a compact pipeline run summary.
    """
    print("High-cost claim model pipeline completed.")
    print("Exported evidence files:")

    for output_name, file_path in exported_paths.items():
        print(f"- {output_name}: {file_path}")



if __name__ == "__main__":
    exported_paths = run_high_cost_claim_pipeline()
    print_pipeline_summary(exported_paths)
    
