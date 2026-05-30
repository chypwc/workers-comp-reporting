"""
Load the high-cost claim modelling dataset from SQL Server.

This module is deliberately small: it only knows how to connect to the
configured SQL view and return the full modelling dataset as a pandas DataFrame.
Filtering, feature selection, and train/test splitting happen in later modules.
"""

from __future__ import annotations

import pandas as pd 
import pyodbc 


from scripts.ml_high_cost_claims.config import (
    SQL_CONNECTION_STRING, TARGET_COLUMN, get_source_query, )


def get_connection() -> pyodbc.Connection:
    """
    Create a SQL Server connection using the shared project configuration.

    The connection string currently uses Windows authentication by default,
    because the project SQL Server is running locally on the desktop.
    """
    return pyodbc.connect(SQL_CONNECTION_STRING)


def load_model_dataset() -> pd.DataFrame:
    """
    Load the full high-cost claim modelling dataset from the configured SQL view.

    No reporting-period filter is applied. The model uses the whole curated
    modelling dataset so that train/test splitting is handled consistently in
    the ML pipeline.
    """
    query = get_source_query()

    with get_connection() as connection:
        dataset = pd.read_sql(query, connection)

    return dataset


def validate_model_dataset(dataset: pd.DataFrame) -> None:
    """
    Run basic structural checks after loading the SQL modelling dataset.

    These checks fail early if the SQL view is empty or if the expected target
    column is missing. Deeper feature validation happens in feature_engineering.py.
    """
    if dataset.empty:
        raise ValueError("The high-cost claim modelling dataset is empty.")
    
    if TARGET_COLUMN  not in dataset.columns:
        raise ValueError(
            f"Expected target column '{TARGET_COLUMN }' was not found."
        )
    

def load_validated_model_dataset() -> pd.DataFrame:
    """
    Load the SQL modelling dataset and run basic structural validation.

    This is the main function other modules should call when they need the
    modelling dataset.
    """
    dataset = load_model_dataset()
    validate_model_dataset(dataset)
    return dataset


if __name__ == "__main__":
    df = load_validated_model_dataset()

    print("High-cost claim modelling dataset loaded successfully.")
    print(f"Rows: {len(df):,}")
    print(f"Columns: {len(df.columns):,}")
    print(f"Target column: {TARGET_COLUMN}")
    print(f"High-cost target count: {int(df[TARGET_COLUMN].sum()):,}")
    print(f"High-cost target rate: {df[TARGET_COLUMN].mean():.2%}")