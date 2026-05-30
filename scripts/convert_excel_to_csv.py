from pathlib import Path

import pandas as pd


PROJECT_ROOT = Path(__file__).resolve().parents[1]
RAW_EXCEL_DIR = PROJECT_ROOT / "data" / "raw_excel"
RAW_CSV_DIR = PROJECT_ROOT / "data" / "raw_csv"


def convert_excel_file(excel_path: Path) -> tuple[Path, int, int]:
    """Convert one raw Excel extract to CSV while preserving folder structure."""
    relative_path = excel_path.relative_to(RAW_EXCEL_DIR)
    csv_path = RAW_CSV_DIR / relative_path.with_suffix(".csv")

    # The synthetic extracts use one worksheet. Reading without a sheet name
    # keeps the script simple and mirrors a controlled source extract load.
    df = pd.read_excel(excel_path)

    csv_path.parent.mkdir(parents=True, exist_ok=True)
    df.to_csv(csv_path, index=False, encoding="utf-8-sig")

    return csv_path, len(df), len(df.columns)


def main() -> None:
    """Convert all raw Excel extracts into CSV files for SQL Server loading."""
    if not RAW_EXCEL_DIR.exists():
        raise FileNotFoundError(f"Raw Excel folder not found: {RAW_EXCEL_DIR}")

    excel_files = sorted(RAW_EXCEL_DIR.rglob("*.xlsx"))

    if not excel_files:
        raise FileNotFoundError(f"No Excel files found under: {RAW_EXCEL_DIR}")

    print("Converting raw Excel extracts to CSV")
    print(f"source: {RAW_EXCEL_DIR}")
    print(f"target: {RAW_CSV_DIR}")
    print()

    for excel_path in excel_files:
        csv_path, row_count, column_count = convert_excel_file(excel_path)
        relative_csv_path = csv_path.relative_to(PROJECT_ROOT)
        print(
            f"OK | {relative_csv_path} | "
            f"rows={row_count:,} | columns={column_count}"
        )

    print()
    print(f"converted files: {len(excel_files)}")


if __name__ == "__main__":
    main()
