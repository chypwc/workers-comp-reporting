import pandas as pd


def require_columns(df: pd.DataFrame, required_columns: list[str], extract_name: str) -> None:
    """Raise an error if an extract is missing required columns."""
    missing_columns = [column for column in required_columns if column not in df.columns]

    if missing_columns:
        raise ValueError(
            f"{extract_name} is missing required columns: {', '.join(missing_columns)}"
        )


def require_unique(df: pd.DataFrame, column: str, extract_name: str) -> None:
    """Raise an error if a source identifier is not unique."""
    duplicate_count = df[column].duplicated().sum()

    if duplicate_count > 0:
        raise ValueError(
            f"{extract_name} has {duplicate_count} duplicate values in {column}"
        )


def require_not_empty(df: pd.DataFrame, extract_name: str) -> None:
    """Raise an error if a generated extract has no rows."""
    if df.empty:
        raise ValueError(f"{extract_name} has no rows")


def validate_common_metadata(df: pd.DataFrame, extract_name: str) -> None:
    """Check that every extract has the standard source metadata fields."""
    required_columns = [
        "source_system",
        "extract_date",
        "reporting_period",
        "source_file_name",
    ]

    require_columns(df, required_columns, extract_name)
