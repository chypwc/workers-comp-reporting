"""
Prepare model features and target for the high-cost claim risk model.

This module owns feature selection and preprocessing setup. It uses the
production-conservative feature set defined in config.py and keeps governance
or caveat fields out of the model inputs.
"""

from __future__ import annotations

import pandas as pd

from scripts.ml_high_cost_claims.config import (
    BINARY_FEATURES,
    CATEGORICAL_FEATURES,
    FEATURE_COLUMNS,
    PROFILE_COLUMNS,
    RECORD_ID_COLUMNS,
    TARGET_COLUMN,
)


def validate_required_columns(dataset: pd.DataFrame) -> None:
    """
    Confirm the loaded dataset contains all columns needed for modelling.

    This fails early if the SQL view changes or if a feature listed in config.py
    is missing from the modelling dataset.
    """
    required_columns = set(FEATURE_COLUMNS + RECORD_ID_COLUMNS + PROFILE_COLUMNS + [TARGET_COLUMN])
    missing_columns = sorted(required_columns - set(dataset.columns))

    if missing_columns:
        raise ValueError(
            "The modelling dataset is missing required columns: "
            + ", ".join(missing_columns)
        )
    

def split_dataset_parts(dataset: pd.DataFrame) -> tuple[pd.DataFrame, pd.Series, pd.DataFrame]:
    """
    Split the loaded dataset into model features, target, and profile columns.

    Returns:
        X: production-conservative model input features.
        y: high-cost claim target flag.
        profile: record identifiers and governance/profile columns kept out of
            model training.
    """
    validate_required_columns(dataset)

    X = dataset[FEATURE_COLUMNS].copy()
    y = dataset[TARGET_COLUMN].copy()

    profile_columns = RECORD_ID_COLUMNS + PROFILE_COLUMNS
    profile = dataset[profile_columns].copy()

    return X, y, profile


def build_preprocessor():
    """
    Build the preprocessing pipeline for the selected feature set.

    Categorical features are imputed and one-hot encoded. Binary features are
    imputed with the most common value and passed through as numeric flags.
    """
    from sklearn.compose import ColumnTransformer
    from sklearn.impute import SimpleImputer
    from sklearn.pipeline import Pipeline
    from sklearn.preprocessing import OneHotEncoder

    categorical_pipeline = Pipeline(
        steps=[
            ("imputer", SimpleImputer(strategy="constant", fill_value="Unknown")),
            ("onehot", OneHotEncoder(handle_unknown="ignore"))
        ]
    )

    binary_pipeline = Pipeline(
        steps=[
            ("imputer", SimpleImputer(strategy="most_frequent"))
        ]
    )

    preprocessor = ColumnTransformer(
        transformers=[
            ("categorical", categorical_pipeline, CATEGORICAL_FEATURES),
            ("binary", binary_pipeline, BINARY_FEATURES),
        ]
    )

    return preprocessor


if __name__ == "__main__":
    from scripts.ml_high_cost_claims.data_loader import load_validated_model_dataset

    dataset = load_validated_model_dataset()
    X, y, profile = split_dataset_parts(dataset)

    preprocessor = build_preprocessor()
    transformed_X = preprocessor.fit_transform(X)

    print("Feature engineering smoke test passed.")
    print(f"Input rows: {len(X):,}")
    print(f"Input feature columns: {len(X.columns):,}")
    print(f"Transformed feature columns: {transformed_X.shape[1]:,}")
    print(f"Target positive count: {int(y.sum()):,}")
    print(f"Profile columns: {list(profile.columns)}")