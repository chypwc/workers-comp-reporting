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


ASSESSMENT_TYPES = [
    "Claims Management",
    "Rehabilitation Management",
    "Data Quality",
    "Privacy and Disclosure",
    "Reporting Timeliness",
]

ASSESSOR_TEAMS = [
    "Scheme Assurance",
    "Data and Analytics",
    "Injury Management",
    "Finance Reporting",
]

ASSESSMENT_PERIOD_DATES = {
    "2024-25 Q1": ["2024-10-15", "2024-11-15", "2024-12-15"],
    "2024-25 Q2": ["2025-01-15", "2025-02-14", "2025-03-14"],
    "2024-25 Q3": ["2025-04-15", "2025-05-15", "2025-06-15"],
    "2024-25 Q4": ["2025-06-30"],
}


def choose_conformance_score(assessment_type: str) -> int:
    """Choose a conformance score using a realistic assurance spread."""
    base_score = {
        "Claims Management": random.randint(68, 95),
        "Rehabilitation Management": random.randint(65, 94),
        "Data Quality": random.randint(70, 98),
        "Privacy and Disclosure": random.randint(75, 99),
        "Reporting Timeliness": random.randint(60, 96),
    }[assessment_type]

    if random.random() < 0.10:
        base_score -= random.randint(8, 18)

    return max(min(base_score, 100), 0)


def rate_conformance(score: int, target_score: int) -> str:
    """Convert a score to a source-like conformance rating."""
    if score >= target_score:
        return "Meets"

    if score >= target_score - 15:
        return "Partially Meets"

    return "Does Not Meet"


def generate_conformance_assessments(
    agencies_workplaces_df: pd.DataFrame,
    min_assessment_count: int,
    max_assessment_count: int,
) -> pd.DataFrame:
    """Generate assurance/conformance assessment rows by agency."""
    agency_base = (
        agencies_workplaces_df[
            [
                "agency_source_code",
                "agency_reporting_name",
            ]
        ]
        .drop_duplicates()
        .reset_index(drop=True)
    )

    assessment_count = random.randint(min_assessment_count, max_assessment_count)
    agencies = agency_base.to_dict("records")
    records = []

    for row_index in range(assessment_count):
        agency = random.choice(agencies)
        assessment_type = random.choice(ASSESSMENT_TYPES)
        assessment_period = random.choice(list(ASSESSMENT_PERIOD_DATES.keys()))
        target_score = 85 if assessment_type != "Reporting Timeliness" else 90
        conformance_score = choose_conformance_score(assessment_type)

        records.append(
            {
                "source_assessment_id": make_id("ASSR", row_index + 1),
                "financial_year": "2024-25",
                "assessment_period": assessment_period,
                "agency_source_code": agency["agency_source_code"],
                "agency_reporting_name": agency["agency_reporting_name"],
                "assessment_type": assessment_type,
                "assessment_date": random.choice(
                    ASSESSMENT_PERIOD_DATES[assessment_period]
                ),
                "conformance_score": conformance_score,
                "conformance_rating_raw": rate_conformance(
                    conformance_score,
                    target_score,
                ),
                "target_score": target_score,
                "assessor_team": random.choice(ASSESSOR_TEAMS),
            }
        )

    df = pd.DataFrame(records)

    df["source_system"] = SOURCE_SYSTEMS["conformance_assessments"]
    df["extract_date"] = EXTRACT_DATE
    df["reporting_period"] = REPORTING_PERIOD
    df["source_file_name"] = build_extract_file_name(
        "conformance_assessments",
        REPORTING_PERIOD_TOKEN,
        EXTRACT_DATE_TOKEN,
    )

    return df
