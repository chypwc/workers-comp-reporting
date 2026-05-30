"""
Export high-cost claim model evidence outputs.

This module writes portfolio evidence files after model training, comparison,
and scoring. It does not train models itself.
"""

from __future__ import annotations

from pathlib import Path
from typing import Any

import pandas as pd
from sklearn.base import BaseEstimator


from scripts.ml_high_cost_claims.config import MODEL_OUTPUT_DIR, ensure_output_dirs
from scripts.ml_high_cost_claims.train import TrainedModelResult


def prepare_model_output_dir() -> Path:
    """
    Ensure the high-cost claim model output directory exists.

    Returns the directory path used for all exported ML evidence files.
    """
    ensure_output_dirs()
    MODEL_OUTPUT_DIR.mkdir(parents=True, exist_ok=True)

    return MODEL_OUTPUT_DIR


def serialise_params(params: Any) -> str:
    """
    Convert model parameter objects into a stable text value for CSV export.

    Grid-search parameters are stored as dictionaries. CSV files do not preserve
    Python objects cleanly, so the dictionary is converted to a readable string.
    """
    if params is None:
        return ""

    if isinstance(params, dict):
        return "; ".join(
            f"{key}={value}"
            for key, value in sorted(params.items())
        )

    return str(params)


def export_model_comparison(
    comparison: pd.DataFrame,
    output_dir: Path,
) -> Path:
    """
    Export the full model comparison table.

    The comparison includes candidate models, baselines, ranking metrics, and
    operational top-rank review metrics.
    """
    export_frame = comparison.copy()

    if "best_params" in export_frame.columns:
        export_frame["best_params"] = export_frame["best_params"].apply(serialise_params)

    output_path = output_dir / "model_comparison.csv"
    export_frame.to_csv(output_path, index=False)

    return output_path


def export_metric_leader_metrics(
    comparison: pd.DataFrame,
    metric_leader_name: str,
    output_dir: Path,
) -> Path:
    """
    Export the metric-leading model's comparison row.

    This keeps a compact one-row evidence file for the model selected by the
    agreed ranking metric.
    """
    metric_leader_row = comparison[
        comparison["model_name"] == metric_leader_name
    ].copy()

    if metric_leader_row.empty:
        raise ValueError(
            f"Metric leader '{metric_leader_name}' was not found in comparison results."
        )

    if "best_params" in metric_leader_row.columns:
        metric_leader_row["best_params"] = metric_leader_row["best_params"].apply(
            serialise_params
        )

    output_path = output_dir / "metric_leader_metrics.csv"
    metric_leader_row.to_csv(output_path, index=False)

    return output_path


def export_scored_records(
    scored_records: pd.DataFrame,
    output_dir: Path,
) -> Path:
    """
    Export scored holdout records for portfolio inspection.

    The scored records should contain reporting-safe profile fields, model risk
    score, score rank, score percentile, and rank-based review flag.
    """
    output_path = output_dir / "scored_claims.csv"
    scored_records.to_csv(output_path, index=False)

    return output_path


def build_train_test_profile(
    y_train: pd.Series,
    y_test: pd.Series,
    profile_train: pd.DataFrame,
    profile_test: pd.DataFrame,
) -> pd.DataFrame:
    """
    Build a compact train/test split profile for portfolio evidence.

    This confirms target balance and review-record distribution across the split.
    """
    rows = []

    for split_name, y_split, profile_split in [
        ("train", y_train, profile_train),
        ("test", y_test, profile_test),
    ]:
        row_count = len(y_split)
        positive_count = int(y_split.sum())

        rows.append(
            {
                "split_name": split_name,
                "row_count": row_count,
                "high_cost_target_count": positive_count,
                "high_cost_target_rate": positive_count / row_count if row_count else 0.0,
                "model_record_review_required_count": int(
                    profile_split["model_record_review_required_flag"].sum()
                )
                if "model_record_review_required_flag" in profile_split.columns
                else 0,
            }
        )

    return pd.DataFrame(rows)


def export_train_test_profile(
    train_test_profile: pd.DataFrame,
    output_dir: Path,
) -> Path:
    """
    Export the train/test split profile.
    """
    output_path = output_dir / "train_test_profile.csv"
    train_test_profile.to_csv(output_path, index=False)

    return output_path


def get_transformed_feature_names(
    fitted_model: BaseEstimator,
) -> list[str]:
    """
    Return feature names after preprocessing.

    The fitted model pipeline is expected to contain a 'preprocessor' step.
    That step expands categorical features through one-hot encoding.
    """
    if not hasattr(fitted_model, "named_steps"):
        raise TypeError("Expected a fitted Pipeline with named_steps.")

    preprocessor = fitted_model.named_steps.get("preprocessor")

    if preprocessor is None:
        raise ValueError("The fitted model pipeline does not contain a preprocessor step.")

    return list(preprocessor.get_feature_names_out())


def build_feature_importance(
    model_name: str,
    fitted_model: BaseEstimator,
) -> pd.DataFrame:
    """
    Build feature-importance or coefficient output for a fitted model.

    Tree-based models expose feature_importances_. 
    Logistic regression exposes coefficients. 
    Both are treated as interpretation aids, not causal evidence.
    """
    feature_names = get_transformed_feature_names(fitted_model)
    classifier = fitted_model.named_steps.get("classifier")

    if classifier is None:
        raise ValueError("The fitted model pipeline does not contain a classifier step.")
    
    if hasattr(classifier, "feature_importances_"):
        importance_frame = pd.DataFrame(
            {
                "model_name": model_name,
                "feature_name": feature_names,
                "importance_type": "feature_importance",
                "importance_value": classifier.feature_importances_,
            }
        )
    elif hasattr(classifier, "coef_"):
        coefficients = classifier.coef_[0]

        importance_frame = pd.DataFrame(
            {
                "model_name": model_name,
                "feature_name": feature_names,
                "importance_type": "coefficient",
                "importance_value": coefficients,
            }
        )
    else:
        importance_frame = pd.DataFrame(
            {
                "model_name": [model_name],
                "feature_name": [""],
                "importance_type": ["not_available"],
                "importance_value": [pd.NA],
            }
        )

    importance_frame["absolute_importance_value"] = importance_frame[
        "importance_value"
    ].abs()

    return importance_frame.sort_values(
        by="absolute_importance_value",
        ascending=False,
    ).reset_index(drop=True)


def export_feature_importance(
    feature_importance: pd.DataFrame,
    output_dir: Path,
    file_name: str = "feature_importance.csv",
) -> Path:
    """
    Export model feature-importance or coefficient output.
    """
    output_path = output_dir / file_name
    feature_importance.to_csv(output_path, index=False)

    return output_path


def export_output_manifest(
    exported_paths: dict[str, Path],
    output_dir: Path,
) -> Path:
    """
    Export a manifest of generated evidence files.
    This records which evidence files were written.
    """
    manifest = pd.DataFrame(
        [
            {
                "output_name": output_name,
                "file_path": str(file_path),
            }
            for output_name, file_path in exported_paths.items()
        ]
    )

    output_path = output_dir / "output_manifest.csv"
    manifest.to_csv(output_path, index=False)

    return output_path


def export_standard_outputs(
    comparison: pd.DataFrame,
    metric_leader_name: str,
    trained_results: list[TrainedModelResult],
    scored_records: pd.DataFrame,
    y_train: pd.Series,
    y_test: pd.Series,
    profile_train: pd.DataFrame,
    profile_test: pd.DataFrame,
) -> dict[str, Path]:
    """
    Export the standard high-cost claim model evidence pack.

    The metric leader is selected by validation performance. Feature
    interpretation is exported from simpler companion models only:
    logistic regression and decision tree.
    """
    output_dir = prepare_model_output_dir()

    train_test_profile = build_train_test_profile(
        y_train=y_train,
        y_test=y_test,
        profile_train=profile_train,
        profile_test=profile_test,
    )

    interpretability_frames = []

    for result in trained_results:
        if result.model_name in {"logistic_regression", "decision_tree"}:
            interpretability_frames.append(
                build_feature_importance(
                    model_name=result.model_name,
                    fitted_model=result.best_estimator,
                )
            )

    interpretable_feature_importance = (
        pd.concat(interpretability_frames, ignore_index=True)
        if interpretability_frames
        else pd.DataFrame()
    )

    exported_paths = {
        "model_comparison": export_model_comparison(
            comparison=comparison,
            output_dir=output_dir,
        ),
        "metric_leader_metrics": export_metric_leader_metrics(
            comparison=comparison,
            metric_leader_name=metric_leader_name,
            output_dir=output_dir,
        ),
        "interpretable_feature_importance": export_feature_importance(
            feature_importance=interpretable_feature_importance,
            output_dir=output_dir,
            file_name="interpretable_feature_importance.csv",
        ),
        "scored_claims": export_scored_records(
            scored_records=scored_records,
            output_dir=output_dir,
        ),
        "train_test_profile": export_train_test_profile(
            train_test_profile=train_test_profile,
            output_dir=output_dir,
        ),
    }

    exported_paths["output_manifest"] = export_output_manifest(
        exported_paths=exported_paths,
        output_dir=output_dir,
    )

    return exported_paths


if __name__ == "__main__":
    from scripts.ml_high_cost_claims.compare_models import (
        add_model_ranking,
        compare_trained_models,
        identify_metric_leader,
    )
    from scripts.ml_high_cost_claims.data_loader import load_validated_model_dataset
    from scripts.ml_high_cost_claims.evaluate import score_records
    from scripts.ml_high_cost_claims.feature_engineering import split_dataset_parts
    from scripts.ml_high_cost_claims.train import (
        create_train_test_split,
        train_candidate_models,
    )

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

    metric_leader_result = next(
        result
        for result in trained_results
        if result.model_name == metric_leader_name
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

    print("Export outputs smoke test completed.")
    print(f"Metric leader: {metric_leader_name}")
    print("Exported files:")

    for output_name, file_path in exported_paths.items():
        print(f"- {output_name}: {file_path}")