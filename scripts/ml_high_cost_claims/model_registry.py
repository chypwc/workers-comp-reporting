"""
Register candidate models for the high-cost claim risk model.

This module keeps model definitions separate from training. The training module
will combine these classifiers with the shared preprocessing pipeline and the
parameter grids defined in config.py.
"""

from __future__ import annotations

from sklearn.linear_model import LogisticRegression
from sklearn.tree import DecisionTreeClassifier
from sklearn.ensemble import RandomForestClassifier

from scripts.ml_high_cost_claims.config import RANDOM_SEED

try:
    from xgboost import XGBClassifier
except ImportError:
    XGBClassifier = None


def get_candidate_models() -> dict:
    """
    Return the candidate classifiers used in the model comparison.

    The models are returned as unfitted estimators. Training, cross-validation,
    and parameter search are handled later in train.py.
    """
    models = {
        "logistic_regression": LogisticRegression(
            max_iter=1000,
            random_state=RANDOM_SEED,
        ),
        "decision_tree": DecisionTreeClassifier(
            random_state=RANDOM_SEED,
        ),
        "random_forest": RandomForestClassifier(
            random_state=RANDOM_SEED,
            n_jobs=-1,      # use all available CPU cores.
        ),
    }

    if XGBClassifier is not None:
        models["xgboost"] = XGBClassifier(
            objective="binary:logistic",
            eval_metric="logloss",
            random_state=RANDOM_SEED,
            n_jobs=-1,      # use available CPU cores.
        )

    return models



def validate_model_registry(model_names: list[str], parameter_grid_names: list[str]) -> None:
    """
    Confirm every registered model has a matching parameter grid.

    This prevents a training-time failure where a model is registered but no
    tuning grid exists in config.py.
    """
    missing_grids = sorted(set(model_names) - set(parameter_grid_names))

    if missing_grids:
        raise ValueError(
            "The following models do not have parameter grids in config.py: "
            + ", ".join(missing_grids)
        )
    

if __name__ == "__main__":
    from scripts.ml_high_cost_claims.config import MODEL_PARAM_GRIDS

    candidate_models = get_candidate_models()
    validate_model_registry(
        model_names=list(candidate_models.keys()),
        parameter_grid_names=list(MODEL_PARAM_GRIDS.keys()),
    )

    print("Model registry smoke test passed.")
    print("Registered models:")
    for model_name in candidate_models:
        print(f"- {model_name}")