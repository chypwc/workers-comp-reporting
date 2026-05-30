import random

import pandas as pd

from scripts.synthetic_config import (
    EXTRACT_DATE,
    EXTRACT_DATE_TOKEN,
    REPORTING_PERIOD,
    REPORTING_PERIOD_TOKEN,
    SOURCE_SYSTEMS,
)
from scripts.utils.dates import add_days, random_date_between
from scripts.utils.excel_writer import build_extract_file_name
from scripts.utils.ids import make_incident_number, make_id


INJURY_TYPES = [
    "Sprain or strain",
    "Fracture",
    "Laceration",
    "Psychological injury",
    "Contusion",
    "Burn",
    "Respiratory condition",
    "Other/Unclear",
]

INJURY_MECHANISMS = [
    "Body stressing",
    "Falls, trips and slips",
    "Being hit by moving object",
    "Mental stress",
    "Vehicle incident",
    "Hitting objects with body",
    "Heat or chemical exposure",
    "Other/Unclear",
]



def classify_psychological_physical(injury_type: str) -> str:
    """Classify injury type into a broad reporting group."""
    if injury_type == "Psychological injury":
        return "Psychological"
    if injury_type == "Other/Unclear":
        return "Other"
    return "Physical"


def choose_injury_type(injury_mechanism: str) -> str:
    """Choose an injury type that broadly matches the mechanism."""
    if injury_mechanism == "Mental stress":
        return random.choices(
            ["Psychological injury", "Other/Unclear"],
            weights=[85, 15],
            k=1,
        )[0]

    if injury_mechanism == "Falls, trips and slips":
        return random.choices(
            ["Sprain or strain", "Fracture", "Contusion", "Laceration"],
            weights=[45, 20, 25, 10],
            k=1,
        )[0]

    if injury_mechanism == "Body stressing":
        return random.choices(
            ["Sprain or strain", "Contusion", "Other/Unclear"],
            weights=[70, 20, 10],
            k=1,
        )[0]

    if injury_mechanism == "Being hit by moving object":
        return random.choices(
            ["Contusion", "Fracture", "Laceration", "Sprain or strain"],
            weights=[40, 25, 20, 15],
            k=1,
        )[0]

    if injury_mechanism == "Heat or chemical exposure":
        return random.choices(
            ["Burn", "Respiratory condition", "Other/Unclear"],
            weights=[45, 35, 20],
            k=1,
        )[0]

    return random.choices(
        INJURY_TYPES,
        weights=[25, 8, 10, 12, 12, 5, 5, 23],
        k=1,
    )[0]


def choose_lost_time_flag(injury_type: str, injury_mechanism: str) -> bool:
    """Choose lost-time status using injury-specific probabilities."""
    probability = 0.25

    if injury_type in ["Fracture", "Psychological injury"]:
        probability = 0.65
    elif injury_type == "Sprain or strain":
        probability = 0.45
    elif injury_type in ["Burn", "Respiratory condition"]:
        probability = 0.35

    if injury_mechanism == "Mental stress":
        probability += 0.10

    return random.random() < min(probability, 0.85)


def choose_serious_incident_flag(
    injury_type: str,
    injury_mechanism: str,
    lost_time_flag: bool,
) -> bool:
    """Choose serious incident status based on injury severity signals."""
    probability = 0.03

    if injury_type == "Fracture":
        probability += 0.18
    if injury_type == "Psychological injury":
        probability += 0.08
    if injury_mechanism in ["Vehicle incident", "Heat or chemical exposure"]:
        probability += 0.08
    if lost_time_flag:
        probability += 0.05

    return random.random() < min(probability, 0.35)


def choose_initial_days_lost(injury_type: str, lost_time_flag: bool) -> int:
    """Choose initial days lost with heavier values for more severe injury types."""
    if not lost_time_flag:
        return 0

    if injury_type == "Psychological injury":
        return random.choice([5, 10, 15, 20, 30, 45])
    if injury_type == "Fracture":
        return random.choice([5, 10, 15, 20, 30])
    if injury_type == "Sprain or strain":
        return random.choice([1, 2, 3, 5, 10, 15])

    return random.choice([1, 2, 3, 5, 10])


def choose_incident_status(incident_date, incident_end_date) -> str:
    """Choose status so recent incidents are more likely to remain open."""
    days_to_period_end = (incident_end_date - incident_date).days

    if days_to_period_end <= 30:
        return random.choices(
            ["Open", "Under Review", "Closed"],
            weights=[35, 45, 20],
            k=1,
        )[0]

    return random.choices(
        ["Open", "Under Review", "Closed"],
        weights=[5, 15, 80],
        k=1,
    )[0]


def generate_incident_extract(
    worker_reference_df: pd.DataFrame,
    incident_count: int,
) -> pd.DataFrame:
    """Generate workplace incident records linked to synthetic workers."""
    records = []

    incident_start_date = pd.to_datetime("2024-07-01").date()
    incident_end_date = pd.to_datetime("2025-06-30").date()

    for incident_number in range(1, incident_count + 1):
        worker = worker_reference_df.sample(1).iloc[0]

        incident_date = random_date_between(incident_start_date, incident_end_date)
        reported_lag_days = random.choices(
            [0, 1, 2, 3, 7, 14, 30],
            weights=[25, 30, 20, 10, 8, 5, 2],
            k=1,
        )[0]
        incident_reported_date = add_days(incident_date, reported_lag_days)

        injury_mechanism = random.choices(
            INJURY_MECHANISMS,
            weights=[26, 20, 10, 14, 7, 8, 4, 11],
            k=1,
        )[0]
        injury_type = choose_injury_type(injury_mechanism)
        lost_time_flag = choose_lost_time_flag(injury_type, injury_mechanism)
        serious_incident_flag = choose_serious_incident_flag(
            injury_type,
            injury_mechanism,
            lost_time_flag,
        )
        initial_days_lost = choose_initial_days_lost(injury_type, lost_time_flag)

        records.append(
            {
                "source_incident_id": make_id("I", incident_number),
                "incident_number": make_incident_number(incident_number),
                "source_worker_id": worker["source_worker_id"],
                "agency_source_code": worker["agency_source_code"],
                "business_unit_source_code": worker["business_unit_source_code"],
                "workplace_source_code": worker["workplace_source_code"],
                "incident_date": incident_date.isoformat(),
                "incident_reported_date": incident_reported_date.isoformat(),
                "injury_type_raw": injury_type,
                "injury_mechanism_raw": injury_mechanism,
                "psychological_physical_flag": classify_psychological_physical(injury_type),
                "serious_incident_flag": serious_incident_flag,
                "lost_time_flag": lost_time_flag,
                "initial_days_lost": initial_days_lost,
                "incident_status_raw": choose_incident_status(incident_date, incident_end_date),
            }
        )

    df = pd.DataFrame(records)

    df["source_system"] = SOURCE_SYSTEMS["incident_extract"]
    df["extract_date"] = EXTRACT_DATE
    df["reporting_period"] = REPORTING_PERIOD
    df["source_file_name"] = build_extract_file_name(
        "incident_extract",
        REPORTING_PERIOD_TOKEN,
        EXTRACT_DATE_TOKEN,
    )

    return df
