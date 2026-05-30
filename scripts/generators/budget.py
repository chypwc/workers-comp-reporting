import random

import pandas as pd

from scripts.synthetic_config import (
    EXTRACT_DATE,
    EXTRACT_DATE_TOKEN,
    REPORTING_PERIOD,
    REPORTING_PERIOD_TOKEN,
    SOURCE_SYSTEMS,
)
from scripts.utils.excel_writer import build_extract_file_name
from scripts.utils.ids import make_id


def choose_budget_variance_factor(account_code: str) -> float:
    """Choose a realistic variance factor between actual and budget."""
    if account_code == "500100":
        return random.uniform(0.90, 1.12)

    if account_code == "420200":
        return random.uniform(0.75, 1.25)

    if account_code == "110300":
        return random.uniform(0.90, 1.10)

    return random.uniform(0.85, 1.18)


def generate_budget_extract(
    general_ledger_df: pd.DataFrame,
) -> pd.DataFrame:
    """Generate budget rows from the finance ledger account/cost-centre structure."""
    budget_base = (
        general_ledger_df.groupby(
            [
                "financial_year",
                "period",
                "account_code",
                "account_name_raw",
                "cost_centre_code",
                "agency_source_code",
                "business_unit_source_code",
                "fund_code",
            ],
            as_index=False,
        )
        .agg(actual_net_amount=("net_amount", "sum"))
    )

    records = []

    for row_index, row in budget_base.iterrows():
        variance_factor = choose_budget_variance_factor(row["account_code"])
        budget_amount = round(float(row["actual_net_amount"]) * variance_factor, 2)

        records.append(
            {
                "source_budget_id": make_id("BUD", row_index + 1),
                "financial_year": row["financial_year"],
                "period": row["period"],
                "account_code": row["account_code"],
                "account_name_raw": row["account_name_raw"],
                "cost_centre_code": row["cost_centre_code"],
                "agency_source_code": row["agency_source_code"],
                "business_unit_source_code": row["business_unit_source_code"],
                "fund_code": row["fund_code"],
                "budget_amount": budget_amount,
                "budget_version": "Revised Budget",
            }
        )

    df = pd.DataFrame(records)

    df["source_system"] = SOURCE_SYSTEMS["budget_extract"]
    df["extract_date"] = EXTRACT_DATE
    df["reporting_period"] = REPORTING_PERIOD
    df["source_file_name"] = build_extract_file_name(
        "budget_extract",
        REPORTING_PERIOD_TOKEN,
        EXTRACT_DATE_TOKEN,
    )

    return df
