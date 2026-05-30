"""
Train and tune candidate high-cost claim risk models.

This module owns the training workflow: train/test split, preprocessing/model
pipeline construction, hyperparameter search, and fitted model selection. It
does not load SQL directly and does not export portfolio evidence files.

Full dataset
    -> train/test split
        -> training set
            -> cross-validation folds inside GridSearchCV
                -> During each CV fold:
                    fit preprocessor on that fold's training rows
                    fit model on that fold's training rows
                    score on that fold's validation rows
                    choose best parameters
                    refit best model on all training data
        -> test set
            -> untouched final holdout evaluation
"""

from __future__ import annotations

from dataclasses import dataclass
from typing import Any

import pandas as pd
from sklearn.base import BaseEstimator
from sklearn.model_selection import GridSearchCV, train_test_split
from sklearn.pipeline import Pipeline

from scripts.ml_high_cost_claims.config import (
    CV_FOLDS,
    MODEL_PARAM_GRIDS,
    RANDOM_SEED,
    SCORING_METRIC,
    TEST_SIZE,
)
from scripts.ml_high_cost_claims.feature_engineering import build_preprocessor
from scripts.ml_high_cost_claims.model_registry import (
    get_candidate_models,
    validate_model_registry,
)


@dataclass
class TrainedModelResult:
    """
    Store the fitted output for one candidate model.

    Attributes:
        model_name: Short model name from the model registry.
        best_estimator: Fitted preprocessing + classifier pipeline.
        best_params: Best hyperparameters selected by cross-validation.
        best_cv_score: Best cross-validation score for the configured metric.
    """
    model_name: str
    best_estimator: BaseEstimator
    best_params: dict[str, Any]
    best_cv_score: float
    

def create_train_test_split(
        X: pd.DataFrame,
        y: pd.Series,
        profile: pd.DataFrame
) -> tuple[pd.DataFrame, pd.DataFrame, pd.Series, pd.DataFrame, pd.DataFrame]:
    """
    Create a repeatable stratified train/test split.

    The profile table is split alongside X and y so record identifiers and
    governance flags remain aligned with the model rows.
    """
    return train_test_split(
        X,
        y,
        profile,
        test_size=TEST_SIZE,
        random_state=RANDOM_SEED,
        stratify=y      # keeps the 10% high-cost target rate roughly consistent in both train and test sets.
    )


def build_model_pipeline(classifier: BaseEstimator) -> Pipeline:
    """
    Combine shared preprocessing with one classifier.

    Keeping preprocessing inside the pipeline ensures imputation and encoding
    are fitted only on the training folds during cross-validation.
    That is, missing-value rules are learned only from training data, and 
    one-hot encoded category columns are learned only from training data.
    This prevents preprocessing leakage.
    """
    return Pipeline(
        steps=[
            ("preprocessor", build_preprocessor()),
            ("classifier", classifier)
        ]
    )


def train_single_model(
    model_name: str,
    classifier: BaseEstimator,
    X_train: pd.DataFrame,
    y_train: pd.Series
) -> TrainedModelResult:
    """
    Train and tune one candidate model using cross-validated grid search.

    The returned best_estimator is a fitted preprocessing + classifier pipeline.
    """
    pipeline = build_model_pipeline(classifier)
    parameter_grid = MODEL_PARAM_GRIDS[model_name]

    grid_search = GridSearchCV(
        estimator=pipeline,
        param_grid=parameter_grid,
        scoring=SCORING_METRIC,
        cv=CV_FOLDS,
        n_jobs=-1,
        refit=True,     # After cross-validation chooses the best parameter combination, 
    )                   # scikit-learn refits the best model on the full training set.
    

    grid_search.fit(X_train, y_train)

    return TrainedModelResult(
        model_name=model_name,
        best_estimator=grid_search.best_estimator_,
        best_params=grid_search.best_params_,
        best_cv_score=float(grid_search.best_score_),
    )


def train_candidate_models(
    X_train: pd.DataFrame,
    y_train: pd.Serires,
) -> list[TrainedModelResult]:
    """
    Train and tune all registered candidate models.

    Each model is trained with the same preprocessing pipeline and its matching
    parameter grid from config.py.
    """
    candidate_models = get_candidate_models()

    validate_model_registry(
        model_names=list(candidate_models.keys()),
        parameter_grid_names=list(MODEL_PARAM_GRIDS.keys())
    )

    trained_results: list[TrainedModelResult] = []

    for model_name, classifier in candidate_models.items():
        print(f"Training {model_name}...")
        result = train_single_model(
            model_name=model_name,
            classifier=classifier,
            X_train=X_train,
            y_train=y_train,
        )
        trained_results.append(result)
        print(
            f"Completed {model_name}."
            f"Best {SCORING_METRIC}: {result.best_cv_score:.4f}"
        )

    return trained_results


def select_best_cv_candidate(
    trained_results: list[TrainedModelResult],
) -> TrainedModelResult:
    """
    Select the model with the best cross-validation score.

    This is an initial selection based on training-fold cross-validation.
    Final model choice should also consider holdout test metrics, baseline
    comparison, explainability, and governance caveats.
    """
    if not trained_results:
        raise ValueError("No trained model results were provided.")

    return max(trained_results, key=lambda result: result.best_cv_score)


if __name__ == "__main__":
    from scripts.ml_high_cost_claims.data_loader import load_validated_model_dataset
    from scripts.ml_high_cost_claims.feature_engineering import split_dataset_parts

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

    print("Training smoke test completed.")
    print(f"Train rows: {len(X_train):,}")
    print(f"Test rows: {len(X_test):,}")
    print(f"Candidate models trained: {len(trained_results)}")
    print(
        f"Best CV candidate: {best_cv_candidate.model_name} "
        f"({SCORING_METRIC}={best_cv_candidate.best_cv_score:.4f})"
    )