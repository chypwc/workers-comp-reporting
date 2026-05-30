import random

import pandas as pd

from scripts.synthetic_config import (
    EXTRACT_DATE,
    EXTRACT_DATE_TOKEN,
    REPORTING_PERIOD,
    REPORTING_PERIOD_TOKEN,
    SOURCE_SYSTEMS,
)
from scripts.utils.dates import add_days
from scripts.utils.excel_writer import build_extract_file_name
from scripts.utils.ids import make_claim_number, make_id


CLAIM_STATUSES = ["Lodged", "Pending Liability Decision", "Open", "Active", "Closed", "Rejected"]
CLAIM_TYPES = ["Medical Only", "Lost Time", "Common Law", "Other"]
LIABILITY_STATUSES = ["Accepted", "Pending", "Rejected"]


def choose_claim_lodgement_date(incident_date):
    """Choose a claim lodgement date that is not after the extract date."""
    extract_date = pd.to_datetime(EXTRACT_DATE).date()

    lag_options = [
        (0, 10),
        (1, 25),
        (2, 25),
        (3, 15),
        (7, 15),
        (14, 7),
        (30, 3),
    ]

    valid_options = [
        (lag, weight)
        for lag, weight in lag_options
        if add_days(incident_date, lag) <= extract_date
    ]

    valid_lags = [lag for lag, _ in valid_options]
    valid_weights = [weight for _, weight in valid_options]

    selected_lag = random.choices(valid_lags, weights=valid_weights, k=1)[0]
    return add_days(incident_date, selected_lag)


def choose_claim_type(lost_time_flag: bool, serious_incident_flag: bool) -> str:
    """Choose claim type based on incident severity and lost-time status."""
    if serious_incident_flag and random.random() < 0.15:
        return "Common Law"

    if lost_time_flag:
        return random.choices(
            ["Lost Time", "Medical Only", "Other"],
            weights=[80, 15, 5],
            k=1,
        )[0]

    return random.choices(
        ["Medical Only", "Other"],
        weights=[90, 10],
        k=1,
    )[0]


def choose_liability_status(claim_lodgement_date) -> str:
    """Choose liability status based on claim age at extract date."""
    extract_date = pd.to_datetime(EXTRACT_DATE).date()
    claim_age_days = (extract_date - claim_lodgement_date).days

    if claim_age_days < 7:
        return random.choices(
            LIABILITY_STATUSES,
            weights=[20, 75, 5],
            k=1,
        )[0]

    if claim_age_days < 30:
        return random.choices(
            LIABILITY_STATUSES,
            weights=[60, 30, 10],
            k=1,
        )[0]

    return random.choices(
        LIABILITY_STATUSES,
        weights=[82, 10, 8],
        k=1,
    )[0]


def choose_claim_status(liability_status: str, claim_lodgement_date) -> str:
    """Choose current claim status based on liability decision and claim age."""
    extract_date = pd.to_datetime(EXTRACT_DATE).date()

    if liability_status == "Rejected":
        return "Rejected"

    if liability_status == "Pending":
        return random.choice(["Lodged", "Pending Liability Decision"])

    claim_age_days = (extract_date - claim_lodgement_date).days

    if claim_age_days < 30:
        return random.choices(
            ["Open", "Active"],
            weights=[45, 55],
            k=1,
        )[0]

    if claim_age_days < 90:
        return random.choices(
            ["Open", "Active", "Closed"],
            weights=[20, 65, 15],
            k=1,
        )[0]

    return random.choices(
        ["Open", "Active", "Closed"],
        weights=[10, 45, 45],
        k=1,
    )[0]



def calculate_claim_probability(incident_row) -> float:
    """Estimate whether an incident is likely to become a claim."""
    probability = 0.18

    if incident_row["lost_time_flag"]:
        probability += 0.35
    if incident_row["serious_incident_flag"]:
        probability += 0.25
    if incident_row["injury_type_raw"] in ["Fracture", "Psychological injury"]:
        probability += 0.15
    if incident_row["injury_type_raw"] == "Other/Unclear":
        probability -= 0.05

    return min(max(probability, 0.05), 0.95)


def generate_claims_extract(
    incident_df: pd.DataFrame,
    claim_count: int,
) -> pd.DataFrame:
    """Generate claim records from a weighted sample of incident records."""
    incident_candidates = incident_df.copy()
    incident_candidates["claim_probability"] = incident_candidates.apply(
        calculate_claim_probability,
        axis=1,
    )

    # Weighted sampling means more serious/lost-time incidents are more likely to become claims.
    selected_incidents = incident_candidates.sample(
        n=claim_count,
        weights="claim_probability",
        replace=False,
    ).reset_index(drop=True)

    records = []

    for claim_number_index, incident in selected_incidents.iterrows():
        incident_date = pd.to_datetime(incident["incident_date"]).date()
        claim_lodgement_date = choose_claim_lodgement_date(incident_date)

        liability_status = choose_liability_status(claim_lodgement_date)
        claim_status = choose_claim_status(liability_status, claim_lodgement_date)
        extract_date = pd.to_datetime(EXTRACT_DATE).date()


        if liability_status == "Accepted":
            accepted_lag_options = [3, 7, 14, 21, 30]
            valid_accepted_lags = [
                lag
                for lag in accepted_lag_options
                if add_days(claim_lodgement_date, lag) <= extract_date
            ]

            if valid_accepted_lags:
                claim_accepted_date = add_days(
                    claim_lodgement_date,
                    random.choice(valid_accepted_lags),
                )
            else:
                liability_status = "Pending"
                claim_status = random.choice(["Lodged", "Pending Liability Decision"])
                claim_accepted_date = None
        else:
            claim_accepted_date = None

        if claim_status == "Closed":
            closed_lag_options = [30, 60, 90, 120, 180]
            valid_closed_lags = [
                lag
                for lag in closed_lag_options
                if add_days(claim_lodgement_date, lag) <= extract_date
                and (
                    claim_accepted_date is None
                    or add_days(claim_lodgement_date, lag) >= claim_accepted_date
                )
            ]

            if valid_closed_lags:
                claim_closed_date = add_days(
                    claim_lodgement_date,
                    random.choice(valid_closed_lags),
                )
            else:
                claim_status = "Active"
                claim_closed_date = None
        else:
            claim_closed_date = None


        claim_type = choose_claim_type(
            lost_time_flag=incident["lost_time_flag"],
            serious_incident_flag=incident["serious_incident_flag"],
        )

        if incident["lost_time_flag"]:
            days_lost_to_date = max(
                int(incident["initial_days_lost"]),
                random.choice([5, 10, 15, 20, 30, 45, 60]),
            )
        else:
            days_lost_to_date = 0

        records.append(
            {
                "source_claim_id": make_id("C", claim_number_index + 1),
                "claim_number": make_claim_number(claim_number_index + 1),
                "source_incident_id": incident["source_incident_id"],
                "source_worker_id": incident["source_worker_id"],
                "agency_source_code": incident["agency_source_code"],
                "business_unit_source_code": incident["business_unit_source_code"],
                "workplace_source_code": incident["workplace_source_code"],
                "claim_lodgement_date": claim_lodgement_date.isoformat(),
                "claim_accepted_date": claim_accepted_date.isoformat()
                if claim_accepted_date
                else None,
                "claim_closed_date": claim_closed_date.isoformat()
                if claim_closed_date
                else None,
                "claim_status_raw": claim_status,
                "claim_type_raw": claim_type,
                "liability_status_raw": liability_status,
                "injury_type_raw": incident["injury_type_raw"],
                "psychological_physical_flag": incident["psychological_physical_flag"],
                "lost_time_flag": incident["lost_time_flag"],
                "days_lost_to_date": days_lost_to_date,
            }
        )

    df = pd.DataFrame(records)

    df["source_system"] = SOURCE_SYSTEMS["claims_extract"]
    df["extract_date"] = EXTRACT_DATE
    df["reporting_period"] = REPORTING_PERIOD
    df["source_file_name"] = build_extract_file_name(
        "claims_extract",
        REPORTING_PERIOD_TOKEN,
        EXTRACT_DATE_TOKEN,
    )

    return df


