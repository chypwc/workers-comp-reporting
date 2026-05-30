"""
Evaluate fitted high-cost claim risk models.

This module calculates reusable model metrics on holdout data. It does not train
models, choose hyperparameters, or write output files.
"""

from __future__ import annotations

import numpy as np
import pandas as pd
from sklearn.base import BaseEstimator
from sklearn.metrics import (
    accuracy_score,
    average_precision_score,
    confusion_matrix,
    f1_score,
    precision_score,
    recall_score,
    roc_auc_score,
)


def get_risk_score(
    fitted_model: BaseEstimator,
    X: pd.DataFrame,
) -> np.ndarray:
    """
    Return model risk scores for the positive high-cost class.

    For classifiers that expose predict_proba, the risk score is the predicted
    probability for class 1. We call it a risk score because the portfolio uses
    it for batch ranking and review prioritisation, not as an absolute decision
    threshold.
    """
    if not hasattr(fitted_model, "predict_proba"):
        raise TypeError(
            "The fitted model does not expose predict_proba, which is required "
            "for risk-score based evaluation."
        )

    class_probabilities = fitted_model.predict_proba(X)
    return class_probabilities[:, 1]     # Returns the probability for class 1, which is high-cost claim


def predict_top_ranked_flags(
    risk_scores: np.ndarray,
    selection_rate: float = 0.10,
) -> np.ndarray:
    """
    Convert risk scores into batch-level review flags.

    The flag is assigned to the top selected share of records after sorting by
    risk score. For example, selection_rate=0.10 flags the highest-scoring 10%
    of the scored batch.

    This is different from applying a fixed probability threshold such as 0.5.
    """
    if not 0 < selection_rate <= 1:
        raise ValueError("selection_rate must be greater than 0 and no more than 1.")

    scored_frame = pd.DataFrame(
        {
            "risk_score": risk_scores,
        }
    )
    
    selected_count = max(1, int(len(scored_frame) * selection_rate))

    scored_frame["predicted_high_cost_review_flag"] = 0
    top_ranked_index = (
        scored_frame.sort_values(
            by="risk_score",
            ascending=False,
        )
        .head(selected_count)
        .index
    )

    scored_frame.loc[top_ranked_index, "predicted_high_cost_review_flag"] = 1
    
    return scored_frame["predicted_high_cost_review_flag"].to_numpy()


def calculate_top_rank_capture_rate(
    y_true: pd.Series,
    risk_scores: np.ndarray,
    selection_rate: float = 0.10,
) -> float:
    """
    Calculate the share of true high-cost claims captured in the top-ranked group.

    For example, selection_rate=0.10 means:
    1. Sort records by model risk score from highest to lowest.
    2. Select the top 10% of records.
    3. Calculate what share of all true high-cost claims are captured there.
    """
    if not 0 < selection_rate <= 1:
        raise ValueError("selection_rate must be greater than 0 and no more than 1.")

    evaluation_frame = pd.DataFrame(
        {
            "target": y_true.to_numpy(),
            "risk_score": risk_scores,
        }
    )

    selected_count = max(1, int(len(evaluation_frame) * selection_rate))

    top_ranked = (
        evaluation_frame.sort_values(
            by="risk_score",
            ascending=False,
        )
        .head(selected_count)
    )

    total_positive_count = evaluation_frame["target"].sum()

    if total_positive_count == 0:
        return 0.0

    return float(top_ranked["target"].sum() / total_positive_count)



def evaluate_fitted_model(
    model_name: str,
    fitted_model: BaseEstimator,
    X_test: pd.DataFrame,
    y_test: pd.Series,
    selection_rate: float = 0.10,
) -> dict:
    """
    Evaluate one fitted model on holdout test data.

    Ranking metrics use raw model risk scores. Classification-style metrics use
    a batch review flag assigned to the top selected share of risk scores.
    """
    risk_scores = get_risk_score(
        fitted_model=fitted_model,
        X=X_test,
    )

    review_flags = predict_top_ranked_flags(
        risk_scores=risk_scores,
        selection_rate=selection_rate,
    )

    tn, fp, fn, tp = confusion_matrix(y_test, review_flags, labels=[0, 1]).ravel()

    return {
        "model_name": model_name,
        "selection_rate": selection_rate,
        "roc_auc": roc_auc_score(y_test, risk_scores),
        "average_precision": average_precision_score(y_test, risk_scores),
        "precision": precision_score(y_test, review_flags, zero_division=0),
        "recall": recall_score(y_test, review_flags, zero_division=0),
        "f1": f1_score(y_test, review_flags, zero_division=0),
        "accuracy": accuracy_score(y_test, review_flags),
        "true_negative": int(tn),
        "false_positive": int(fp),
        "false_negative": int(fn),
        "true_positive": int(tp),
        "top_rank_capture_rate": calculate_top_rank_capture_rate(
            y_true=y_test,
            risk_scores=risk_scores,
            selection_rate=selection_rate,
        ),
    }



def score_records(
    fitted_model: BaseEstimator,
    X: pd.DataFrame,
    profile: pd.DataFrame,
    selection_rate: float = 0.10,
) -> pd.DataFrame:
    """
    Return row-level risk scores joined back to profile columns.

    The model produces a risk score for each record. The review flag is assigned
    after ranking all scored records in the batch.
    """
    risk_scores = get_risk_score(
        fitted_model=fitted_model,
        X=X,
    )

    review_flags = predict_top_ranked_flags(
        risk_scores=risk_scores,
        selection_rate=selection_rate,
    )

    scored_records = profile.copy()
    scored_records["predicted_high_cost_risk_score"] = risk_scores
    scored_records["predicted_high_cost_score_rank"] = (
        scored_records["predicted_high_cost_risk_score"]
        .rank(method="first", ascending=False)
        .astype(int)
    )
    scored_records["predicted_high_cost_score_percentile"] = (
        scored_records["predicted_high_cost_risk_score"]
        .rank(method="average", pct=True, ascending=True)
    )
    scored_records["predicted_high_cost_review_flag"] = review_flags

    scored_records = scored_records.sort_values(
        by="predicted_high_cost_score_rank",
        ascending=True,
    ).reset_index(drop=True)

    return scored_records



if __name__ == "__main__":
    from scripts.ml_high_cost_claims.data_loader import load_validated_model_dataset
    from scripts.ml_high_cost_claims.feature_engineering import split_dataset_parts
    from scripts.ml_high_cost_claims.train import (
        create_train_test_split,
        select_best_cv_candidate,
        train_candidate_models,
    )

    dataset = load_validated_model_dataset()
    X, y, profile = split_dataset_parts(dataset)

    X_train, X_test, y_train, y_test, profile_train, profile_test = create_train_test_split(
        X=X,
        y=y,
        profile=profile,
    )

    trained_results = train_candidate_models(
        X_train=X_train,
        y_train=y_train,
    )

    best_cv_candidate = select_best_cv_candidate(trained_results)

    metrics = evaluate_fitted_model(
        model_name=best_cv_candidate.model_name,
        fitted_model=best_cv_candidate.best_estimator,
        X_test=X_test,
        y_test=y_test,
    )

    scored_records = score_records(
        fitted_model=best_cv_candidate.best_estimator,
        X=X_test,
        profile=profile_test,
    )

    print("Evaluation smoke test completed.")
    print(f"Best CV candidate: {best_cv_candidate.model_name}")
    print(f"ROC AUC: {metrics['roc_auc']:.4f}")
    print(f"Average precision: {metrics['average_precision']:.4f}")
    print(f"Precision at top-rank selection: {metrics['precision']:.4f}")
    print(f"Recall at top-rank selection: {metrics['recall']:.4f}")
    print(f"F1 at top-rank selection: {metrics['f1']:.4f}")
    print(f"Top-rank capture rate: {metrics['top_rank_capture_rate']:.4f}")
    print(f"Scored records: {len(scored_records):,}")