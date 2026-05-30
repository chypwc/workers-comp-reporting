from pathlib import Path

import pandas as pd


def build_extract_file_name(
    extract_type: str,
    reporting_period_token: str,
    extract_date_token: str,
) -> str:
    """Build the standard SharePoint/raw extract file name."""
    return f"{extract_type}_{reporting_period_token}_{extract_date_token}.xlsx"


def write_excel_extract(
    df: pd.DataFrame,
    output_dir: Path,
    sharepoint_subfolder: str,
    extract_type: str,
    reporting_period_token: str,
    extract_date_token: str,
    worksheet_name: str = "Data",
) -> Path:
    """Write one raw extract to the expected local SharePoint simulation folder."""
    folder_path = output_dir / sharepoint_subfolder
    folder_path.mkdir(parents=True, exist_ok=True)

    file_name = build_extract_file_name(
        extract_type=extract_type,
        reporting_period_token=reporting_period_token,
        extract_date_token=extract_date_token,
    )

    file_path = folder_path / file_name

    # Each generated extract uses a single worksheet so the SQL load process is simple.
    with pd.ExcelWriter(file_path, engine="openpyxl") as writer:
        df.to_excel(writer, sheet_name=worksheet_name, index=False)

    return file_path
