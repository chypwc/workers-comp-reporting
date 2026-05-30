import random

import pandas as pd

from scripts.synthetic_config import (
    EXTRACT_DATE,
    EXTRACT_DATE_TOKEN,
    REPORTING_PERIOD,
    REPORTING_PERIOD_TOKEN,
    SOURCE_SYSTEMS,
)
from scripts.utils.ids import make_employee_number, make_id
from scripts.utils.excel_writer import build_extract_file_name


# These lists give the synthetic organisation a stable reporting structure.
AGENCIES = [
    ("AG01", "Chief Minister, Treasury and Economic Development Directorate"),
    ("AG02", "Transport Canberra and City Services"),
    ("AG03", "Community Services Directorate"),
    ("AG04", "Justice and Community Safety Directorate"),
    ("AG05", "Education Directorate"),
    ("AG06", "Health Directorate"),
]

# Workplace types are weighted by agency so the synthetic data feels more realistic.
WORKPLACE_TYPES_BY_AGENCY = {
    "AG01": ["Office", "Service Centre"],
    "AG02": ["Depot", "Field Site", "Office"],
    "AG03": ["Service Centre", "Office"],
    "AG04": ["Office", "Field Site", "Service Centre"],
    "AG05": ["Office", "Service Centre"],
    "AG06": ["Service Centre", "Office"],
}


WORKPLACE_REGIONS = ["North Canberra", "South Canberra", "Belconnen", "Tuggeranong", "Gungahlin"]


def add_metadata(df: pd.DataFrame, source_system: str, source_file_name: str) -> pd.DataFrame:
    """Add standard source metadata fields required by every raw extract."""
    df = df.copy()
    df["source_system"] = source_system
    df["extract_date"] = EXTRACT_DATE
    df["reporting_period"] = REPORTING_PERIOD
    df["source_file_name"] = source_file_name
    return df


def generate_agencies_workplaces_reference() -> pd.DataFrame:
    """Generate the organisation and workplace reference extract."""
    records = []

    for agency_code, agency_name in AGENCIES:
        for business_unit_number in range(1, 4):
            business_unit_code = f"{agency_code}-BU{business_unit_number:02d}"
            business_unit_name = f"{agency_name} Business Unit {business_unit_number}"

            for workplace_number in range(1, 6):
                workplace_code = f"{business_unit_code}-WP{workplace_number:02d}"
                workplace_name = f"{agency_name} Workplace {workplace_number}"

                records.append(
                    {
                        "agency_source_code": agency_code,
                        "agency_name_raw": agency_name,
                        "agency_reporting_name": agency_name,
                        "business_unit_source_code": business_unit_code,
                        "business_unit_name_raw": business_unit_name,
                        "business_unit_reporting_name": business_unit_name,
                        "workplace_source_code": workplace_code,
                        "workplace_name_raw": workplace_name,
                        "workplace_reporting_name": workplace_name,
                        "workplace_type": random.choice(WORKPLACE_TYPES_BY_AGENCY[agency_code]),
                        "workplace_region": random.choice(WORKPLACE_REGIONS),
                        "active_from_date": "2020-07-01",
                        "active_to_date": None,
                    }
                )

    df = pd.DataFrame(records)

    return add_metadata(
        df=df,
        source_system=SOURCE_SYSTEMS["agencies_workplaces_reference"],
        source_file_name=build_extract_file_name(
            "agencies_workplaces_reference",
            REPORTING_PERIOD_TOKEN,
            EXTRACT_DATE_TOKEN,
        ),
    )


def generate_worker_reference(
    agencies_workplaces_df: pd.DataFrame,
    worker_count: int,
) -> pd.DataFrame:
    """Generate synthetic workers linked to agency and business unit reference data."""
    records = []

    reference_rows = agencies_workplaces_df[
        [
            "agency_source_code",
            "business_unit_source_code",
            "workplace_source_code",
        ]
    ].drop_duplicates()

    employment_types = ["Full-time", "Part-time", "Casual", "Contractor"]
    genders = ["Female", "Male", "Non-binary", "Not stated"]

    for worker_number in range(1, worker_count + 1):
        org_row = reference_rows.sample(1).iloc[0]
        employment_type = random.choices(
            employment_types,
            weights=[65, 20, 10, 5],
            k=1,
        )[0]

        if employment_type == "Full-time":
            fte_fraction = 1.0
        elif employment_type == "Part-time":
            fte_fraction = random.choice([0.4, 0.5, 0.6, 0.8])
        elif employment_type == "Casual":
            fte_fraction = random.choice([0.2, 0.3, 0.4])
        else:
            fte_fraction = 1.0

        records.append(
            {
                "source_worker_id": make_id("W", worker_number),
                "employee_number": make_employee_number(worker_number),
                "worker_surrogate_id": make_id("WK", worker_number),
                "agency_source_code": org_row["agency_source_code"],
                "business_unit_source_code": org_row["business_unit_source_code"],
                "workplace_source_code": org_row["workplace_source_code"],
                "employment_type": employment_type,
                "fte_fraction": fte_fraction,
                "worker_start_date": "2020-07-01",
                "worker_end_date": None,
                "date_of_birth_year": random.randint(1958, 2005),
                "gender": random.choices(genders, weights=[52, 45, 1, 2], k=1)[0],
            }
        )

    df = pd.DataFrame(records)

    return add_metadata(
        df=df,
        source_system=SOURCE_SYSTEMS["worker_reference"],
        source_file_name=build_extract_file_name(
            "worker_reference",
            REPORTING_PERIOD_TOKEN,
            EXTRACT_DATE_TOKEN,
        ),
    )


def generate_hr_fte_reference(worker_reference_df: pd.DataFrame) -> pd.DataFrame:
    """Generate aggregated HR/FTE denominator data from worker primary workplaces."""
    grouped = (
        worker_reference_df.groupby(
            [
                "agency_source_code",
                "business_unit_source_code",
                "workplace_source_code",
            ]
        )
        .agg(
            headcount=("source_worker_id", "count"),
            fte=("fte_fraction", "sum"),
        )
        .reset_index()
    )

    records = []

    for row_number, row in grouped.iterrows():
        records.append(
            {
                "source_fte_id": make_id("FTE", row_number + 1),
                "financial_year": "2024-25",
                "period": REPORTING_PERIOD,
                "agency_source_code": row["agency_source_code"],
                "business_unit_source_code": row["business_unit_source_code"],
                "workplace_source_code": row["workplace_source_code"],
                "headcount": int(row["headcount"]),
                "fte": round(float(row["fte"]), 2),
            }
        )

    df = pd.DataFrame(records)

    return add_metadata(
        df=df,
        source_system=SOURCE_SYSTEMS["hr_fte_reference"],
        source_file_name=build_extract_file_name(
            "hr_fte_reference",
            REPORTING_PERIOD_TOKEN,
            EXTRACT_DATE_TOKEN,
        ),
    )
