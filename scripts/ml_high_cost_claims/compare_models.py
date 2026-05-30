"""
Compare trained high-cost claim risk models against each other and a baseline.

This module turns trained model results into a comparison table. It does not
train models and does not write files; export is handled separately.
"""

from __future__ import annotations

import pandas as pd

from sklearn.metrics import (
    accuracy_score,
    average_precision_score,
    f1_score,
    precision_score,
    recall_score,
    roc_auc_score,
)

from scripts.ml_high_cost_claims.evaluate import (
    calculate_top_rank_capture_rate,
    evaluate_fitted_model,
)
from scripts.ml_high_cost_claims.train import TrainedModelResult


def evaluate_no_flag_baseline(
        y_test: pd.Series,
) -> dict:
    """
    Evaluate a simple no-model baseline.

    The baseline predicts the high-cost class for no records. This reflects the
    conservative default business position: without a model, no claim is flagged
    for high-cost review by this ML process.
    """
    negative_predictions = pd.Series(0, index=y_test.index)

    true_negative = int((y_test == 0).sum())
    false_negative = int((y_test == 1).sum())

    return {
        "model_name": "baseline_no_flags",
        "selection_rate": None,
        "roc_auc": 0.5,
        "average_precision": float(y_test.mean()),
        "precision": 0.0,
        "recall": 0.0,
        "f1": 0.0,
        "accuracy": float((negative_predictions == y_test).mean()),
        "true_negative": true_negative,
        "false_positive": 0,
        "false_negative": false_negative,
        "true_positive": 0,
        "top_rank_capture_rate": 0.0,
        "best_cv_score": None,
        "best_params": None,
    }


def evaluate_random_selection_baseline(
        y_test: pd.Series,
        random_seed: int = 2026,
        selection_rate: float = 0.10,
) -> dict:
    """
    Evaluate a random-score baseline. Suppose we know high-cost rate is about 10%.

    This is a statistical no-signal comparison. It assigns each test record a
    random risk score, so useful models should outperform it on ROC AUC,
    average precision, and top-decile capture.
    """
    random_scores = pd.Series(
        pd.Series(range(len(y_test))).sample(
            frac=1.0,                       # Sample 100% of the rows
            random_state=random_seed,       
        ).rank(pct=True).to_numpy(),        # rank(pct=True) converts values into percentile ranks.
        index=y_test.index,
    )

    random_predictions = (random_scores >= 1 - selection_rate).astype(int)

    true_negative = int(( (y_test == 0) & (random_predictions == 0) ).sum())
    false_positive = int(( (y_test == 0) & (random_predictions == 1) ).sum())
    false_negative = int(( (y_test == 1) & (random_predictions == 0) ).sum())
    true_positive = int(( (y_test == 1) & (random_predictions == 1) ).sum())

    return {
        "model_name": "baseline_random_selection",
        "selection_rate": selection_rate,
        "roc_auc": roc_auc_score(y_test, random_scores),
        "average_precision": average_precision_score(y_test, random_scores),
        "precision": precision_score(y_test, random_predictions, zero_division=0),
        "recall": recall_score(y_test, random_predictions, zero_division=0),
        "f1": f1_score(y_test, random_predictions, zero_division=0),
        "accuracy": accuracy_score(y_test, random_predictions),
        "true_negative": true_negative,
        "false_positive": false_positive,
        "false_negative": false_negative,
        "true_positive": true_positive,
        "top_rank_capture_rate": calculate_top_rank_capture_rate(
            y_true=y_test,
            risk_scores=random_scores.to_numpy(),
            selection_rate=selection_rate,
        ),
        "best_cv_score": None,
        "best_params": None,
    }


def compare_trained_models(
    trained_results: list[TrainedModelResult],
    X_test: pd.DataFrame,
    y_test: pd.Series,
    selection_rate: float = 0.10,
) -> pd.DataFrame:
    """
    Evaluate all trained candidate models on the same holdout test set.

    The returned table includes two baselines:
    - no-flag baseline: business default with no proactive ML flagging
    - random-selection baseline: no-signal review selection at the target rate
    """
    comparison_rows = [
        evaluate_no_flag_baseline(y_test),
        evaluate_random_selection_baseline(
            y_test,
            selection_rate=selection_rate,
        ),
    ]

    for result in trained_results:
        metrics = evaluate_fitted_model(
            model_name=result.model_name,
            fitted_model=result.best_estimator,
            X_test=X_test,
            y_test=y_test,
            selection_rate=selection_rate,
        )
        metrics["best_cv_score"] = result.best_cv_score
        metrics["best_params"] = result.best_params
        comparison_rows.append(metrics)

    return pd.DataFrame(comparison_rows)


def add_model_ranking(
        comparison: pd.DataFrame,
        ranking_metric: str = "average_precision",
) -> pd.DataFrame:
    """
    Add ranking columns to the model comparison table.

    Baseline rows are retained for context but excluded from the candidate-model
    rank. Candidate models are ranked by the selected metric, with rank 1 as the
    strongest model on that metric.
    """
    ranked = comparison.copy()
    ranked["is_baseline"] = ranked["model_name"].str.startswith("baseline_")

    candidate_mask = ~ranked["is_baseline"]
    ranked["candidate_model_rank"] = pd.NA

    ranked.loc[candidate_mask, "candidate_model_rank"] = (
        ranked.loc[candidate_mask, ranking_metric]
        .rank(method="dense", ascending=False)      # dense ranking handles ties without gaps.
        .astype("Int64")
    )

    ranked = ranked.sort_values(
        by=["is_baseline", "candidate_model_rank", ranking_metric],
        ascending=[True, True, False]
    ).reset_index(drop=True)    # After sorting, pandas keeps the original row index unless you reset it.

    return ranked


def identify_metric_leader(
    ranked_comparison: pd.DataFrame,
    ranking_metric: str = "average_precision",
) -> str:
    """
    Return the candidate model with the strongest value for the ranking metric.

    This is a metric leader, not an automatic production recommendation. Final
    model choice should also consider interpretability, stability, and governance.
    """
    candidate_rows = ranked_comparison[
        ~ranked_comparison["model_name"].str.startswith("baseline_")
    ]

    if candidate_rows.empty:
        raise ValueError("No candidate model rows were found in the comparison table.")

    leader_row = candidate_rows.sort_values(
        by=ranking_metric,
        ascending=False,
    ).iloc[0]

    return str(leader_row["model_name"])



if __name__ == "__main__":
    from scripts.ml_high_cost_claims.data_loader import load_validated_model_dataset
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
    metric_leader = identify_metric_leader(ranked_comparison)

    display_columns = [
        "model_name",
        "candidate_model_rank",
        "average_precision",
        "roc_auc",
        "precision",
        "recall",
        "f1",
        "accuracy",
        "top_rank_capture_rate",
    ]

    print("Model comparison smoke test completed.")
    print(ranked_comparison[display_columns].to_string(index=False))
    print(f"Metric leader: {metric_leader}")