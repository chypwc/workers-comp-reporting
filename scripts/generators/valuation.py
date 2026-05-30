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


LIABILITY_COMPONENTS = [
    "Medical",
    "Weekly Compensation",
    "Rehabilitation",
    "Legal",
    "Common Law Settlement",
    "Other",
]


def estimate_outstanding_multiplier(accident_year: int, injury_group: str, component: str) -> float:
    """Estimate outstanding liability as a multiple of paid claims for a cohort."""
    valuation_year = 2025
    claim_age = max(valuation_year - accident_year, 0)

    if claim_age == 0:
        age_multiplier = 1.80
    elif claim_age == 1:
        age_multiplier = 1.10
    elif claim_age == 2:
        age_multiplier = 0.65
    elif claim_age == 3:
        age_multiplier = 0.35
    else:
        age_multiplier = 0.18

    if injury_group == "Psychological":
        age_multiplier *= 1.45
    elif injury_group == "Other":
        age_multiplier *= 0.80

    component_multiplier = {
        "Medical": 0.75,
        "Weekly Compensation": 1.20,
        "Rehabilitation": 0.65,
        "Legal": 1.35,
        "Common Law Settlement": 2.50,
        "Other": 0.50,
    }[component]

    return age_multiplier * component_multiplier * random.uniform(0.85, 1.20)


def estimate_opening_liability_ratio(accident_year: int) -> float:
    """Estimate opening liability as a ratio of closing liability for the cohort."""
    valuation_year = 2025
    claim_age = max(valuation_year - accident_year, 0)

    if claim_age == 0:
        return random.uniform(0.00, 0.15)
    if claim_age == 1:
        return random.uniform(0.65, 1.05)
    if claim_age == 2:
        return random.uniform(0.80, 1.15)
    if claim_age == 3:
        return random.uniform(0.75, 1.10)

    return random.uniform(0.60, 1.00)


def generate_claim_liability_valuation(
    claims_df: pd.DataFrame,
    claim_payments_df: pd.DataFrame,
    incident_df: pd.DataFrame,
) -> pd.DataFrame:
    """Generate synthetic valuation support rows by accident-year cohort."""
    claims_with_incidents = claims_df.merge(
        incident_df[
            [
                "source_incident_id",
                "incident_date",
            ]
        ],
        on="source_incident_id",
        how="left",
    )

    claims_with_incidents["incident_date"] = pd.to_datetime(
        claims_with_incidents["incident_date"]
    )
    claims_with_incidents["accident_year"] = claims_with_incidents[
        "incident_date"
    ].dt.year

    payment_base = claim_payments_df.merge(
        claims_with_incidents[
            [
                "source_claim_id",
                "accident_year",
                "psychological_physical_flag",
            ]
        ],
        on="source_claim_id",
        how="left",
    )

    payment_base["net_paid_amount"] = (
        payment_base["payment_amount"] - payment_base["recovery_amount"]
    )

    paid_summary = (
        payment_base.groupby(
            [
                "accident_year",
                "psychological_physical_flag",
                "payment_category_raw",
            ],
            as_index=False,
        )
        .agg(
            paid_claims_amount=("net_paid_amount", "sum"),
            paid_recoveries=("recovery_amount", "sum"),
        )
    )

    records = []

    for row_index, row in paid_summary.iterrows():
        accident_year = int(row["accident_year"])
        injury_group = row["psychological_physical_flag"]
        component = row["payment_category_raw"]
        paid_claims_amount = max(float(row["paid_claims_amount"]), 0.0)

        outstanding_multiplier = estimate_outstanding_multiplier(
            accident_year=accident_year,
            injury_group=injury_group,
            component=component,
        )

        gross_outstanding_liability = round(
            paid_claims_amount * outstanding_multiplier,
            2,
        )

        expected_recoveries = round(
            gross_outstanding_liability * random.uniform(0.01, 0.08),
            2,
        )

        net_outstanding_liability = round(
            gross_outstanding_liability - expected_recoveries,
            2,
        )

        opening_ratio = estimate_opening_liability_ratio(accident_year)
        opening_gross_outstanding_liability = round(
            gross_outstanding_liability * opening_ratio,
            2,
        )
        opening_expected_recoveries = round(
            expected_recoveries * opening_ratio,
            2,
        )
        opening_net_outstanding_liability = round(
            opening_gross_outstanding_liability - opening_expected_recoveries,
            2,
        )

        records.append(
            {
                "source_valuation_id": make_id("VAL", row_index + 1),
                "valuation_date": "2025-06-30",
                "financial_year": "2024-25",
                "accident_year": accident_year,
                "claim_cohort": f"{accident_year} - {injury_group}",
                "liability_component_raw": component,
                "paid_claims_amount": round(paid_claims_amount, 2),
                "paid_recoveries": round(float(row["paid_recoveries"]), 2),
                "opening_gross_outstanding_liability": opening_gross_outstanding_liability,
                "opening_expected_recoveries": opening_expected_recoveries,
                "opening_net_outstanding_liability": opening_net_outstanding_liability,
                "gross_outstanding_liability": gross_outstanding_liability,
                "expected_recoveries": expected_recoveries,
                "net_outstanding_liability": net_outstanding_liability,
                "movement_net_outstanding_liability": round(
                    net_outstanding_liability - opening_net_outstanding_liability,
                    2,
                ),
                "discount_rate": 0.035,
                "inflation_rate": 0.032,
            }
        )

    df = pd.DataFrame(records)

    df["source_system"] = SOURCE_SYSTEMS["claim_liability_valuation"]
    df["extract_date"] = EXTRACT_DATE
    df["reporting_period"] = REPORTING_PERIOD
    df["source_file_name"] = build_extract_file_name(
        "claim_liability_valuation",
        REPORTING_PERIOD_TOKEN,
        EXTRACT_DATE_TOKEN,
    )

    return df
