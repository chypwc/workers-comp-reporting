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
from scripts.utils.ids import make_case_number, make_id


CASE_STATUSES = ["Open", "Active", "Closed", "On Hold"]
CASE_TYPES = ["Early Intervention", "Return to Work", "Complex Case"]
CAPACITY_STATUSES = ["Full Capacity", "Partial Capacity", "No Capacity"]


def calculate_case_probability(claim_row) -> float:
    """Estimate whether a claim should have an injury management case."""
    probability = 0.10

    if claim_row["liability_status_raw"] == "Accepted":
        probability += 0.25
    if claim_row["lost_time_flag"]:
        probability += 0.45
    if claim_row["psychological_physical_flag"] == "Psychological":
        probability += 0.30
    if claim_row["claim_type_raw"] == "Common Law":
        probability += 0.35
    if claim_row["claim_status_raw"] in ["Active", "Open"]:
        probability += 0.10
    if claim_row["claim_status_raw"] == "Rejected":
        probability = 0.02

    return min(max(probability, 0.02), 0.95)


def choose_case_type(claim_row) -> str:
    """Choose injury management case type using claim complexity indicators."""
    if claim_row["claim_status_raw"] == "Rejected":
        return "Early Intervention"

    if (
        claim_row["psychological_physical_flag"] == "Psychological"
        or claim_row["claim_type_raw"] == "Common Law"
        or claim_row["days_lost_to_date"] >= 45
    ):
        return random.choices(
            CASE_TYPES,
            weights=[10, 35, 55],
            k=1,
        )[0]

    if claim_row["lost_time_flag"]:
        return random.choices(
            CASE_TYPES,
            weights=[20, 70, 10],
            k=1,
        )[0]

    return random.choices(
        CASE_TYPES,
        weights=[75, 20, 5],
        k=1,
    )[0]


def choose_case_status(claim_row) -> str:
    """Choose current case status in a way that broadly follows claim status."""
    if claim_row["claim_status_raw"] == "Rejected":
        return "Closed"

    if claim_row["claim_status_raw"] == "Closed":
        return random.choices(
            CASE_STATUSES,
            weights=[5, 10, 80, 5],
            k=1,
        )[0]

    if claim_row["claim_status_raw"] == "Active":
        return random.choices(
            CASE_STATUSES,
            weights=[5, 75, 5, 15],
            k=1,
        )[0]

    if claim_row["claim_status_raw"] == "Open":
        return random.choices(
            CASE_STATUSES,
            weights=[45, 45, 0, 10],
            k=1,
        )[0]

    return random.choices(
        CASE_STATUSES,
        weights=[35, 45, 5, 15],
        k=1,
    )[0]


def choose_date_on_or_before(base_date, lag_options, max_date):
    """Choose a date using valid lags that do not exceed max_date."""
    valid_lags = [
        lag
        for lag in lag_options
        if add_days(base_date, lag) <= max_date
    ]

    if not valid_lags:
        return max_date

    return add_days(base_date, random.choice(valid_lags))


def choose_review_dates(case_open_date, case_close_date, case_status, extract_date):
    """Choose review due/completed dates that respect case open/close dates."""
    if case_status == "Closed" and case_close_date:
        valid_due_dates = [
            add_days(case_open_date, lag)
            for lag in [7, 14, 21, 30, 45, 60, 90]
            if add_days(case_open_date, lag) <= case_close_date
        ]

        case_review_due_date = (
            random.choice(valid_due_dates) if valid_due_dates else case_close_date
        )
        case_review_completed_date = choose_date_on_or_before(
            case_review_due_date,
            [0, 1, 2, 3, 5],
            case_close_date,
        )

        return case_review_due_date, case_review_completed_date

    valid_due_dates = [
        add_days(case_open_date, lag)
        for lag in [7, 14, 21, 30, 45, 60, 90]
        if add_days(case_open_date, lag) <= add_days(extract_date, 30)
    ]

    case_review_due_date = (
        random.choice(valid_due_dates) if valid_due_dates else add_days(case_open_date, 7)
    )

    if case_review_due_date <= extract_date and random.random() < 0.70:
        case_review_completed_date = choose_date_on_or_before(
            case_review_due_date,
            [0, 1, 2, 3, 5],
            extract_date,
        )
    else:
        case_review_completed_date = None

    return case_review_due_date, case_review_completed_date


def select_claims_for_cases(
    claim_candidates: pd.DataFrame,
    target_case_count: int,
) -> pd.DataFrame:
    """Select claims without replacement while favouring higher-risk claims."""
    claim_candidates = claim_candidates.copy()

    # This weighted-rank method avoids pandas sampling edge cases for large samples.
    claim_candidates["selection_score"] = claim_candidates["case_probability"].apply(
        lambda probability: random.random() ** (1 / probability)
    )

    return (
        claim_candidates.sort_values("selection_score", ascending=False)
        .head(target_case_count)
        .reset_index(drop=True)
    )


def generate_injury_management_cases(
    claims_df: pd.DataFrame,
    min_case_count: int,
    max_case_count: int,
) -> pd.DataFrame:
    """Generate injury management cases from accepted and higher-risk claims."""
    extract_date = pd.to_datetime(EXTRACT_DATE).date()

    claim_candidates = claims_df.copy()
    claim_candidates["case_probability"] = claim_candidates.apply(
        calculate_case_probability,
        axis=1,
    )

    target_case_count = random.randint(min_case_count, max_case_count)
    target_case_count = min(target_case_count, len(claim_candidates))

    selected_claims = select_claims_for_cases(
        claim_candidates=claim_candidates,
        target_case_count=target_case_count,
    )

    records = []

    for case_index, claim in selected_claims.iterrows():
        claim_lodgement_date = pd.to_datetime(claim["claim_lodgement_date"]).date()

        case_open_date = choose_date_on_or_before(
            claim_lodgement_date,
            [0, 1, 2, 3, 5, 7, 14],
            extract_date,
        )

        initial_contact_date = choose_date_on_or_before(
            case_open_date,
            [0, 1, 2, 3, 5, 7],
            extract_date,
        )

        case_type = choose_case_type(claim)
        case_status = choose_case_status(claim)

        if case_status == "Closed":
            case_close_date = choose_date_on_or_before(
                case_open_date,
                [30, 45, 60, 90, 120, 180],
                extract_date,
            )
        else:
            case_close_date = None

        return_to_work_plan_required_flag = bool(
            claim["lost_time_flag"]
            or claim["psychological_physical_flag"] == "Psychological"
            or case_type in ["Return to Work", "Complex Case"]
        )

        if return_to_work_plan_required_flag:
            return_to_work_plan_start_date = choose_date_on_or_before(
                initial_contact_date,
                [0, 1, 2, 3, 5, 10],
                extract_date,
            )
            return_to_work_goal_date = add_days(
                return_to_work_plan_start_date,
                random.choice([14, 21, 28, 42, 56, 84]),
            )
        else:
            return_to_work_plan_start_date = None
            return_to_work_goal_date = None

        actual_return_to_work_date = None
        if (
            return_to_work_plan_start_date
            and case_status == "Closed"
            and random.random() < 0.75
        ):
            actual_return_to_work_date = choose_date_on_or_before(
                return_to_work_plan_start_date,
                [14, 21, 28, 42, 56, 84, 120],
                extract_date,
            )

        if actual_return_to_work_date:
            capacity_status = "Full Capacity"
        elif claim["days_lost_to_date"] >= 45:
            capacity_status = random.choices(
                CAPACITY_STATUSES,
                weights=[10, 55, 35],
                k=1,
            )[0]
        elif claim["lost_time_flag"]:
            capacity_status = random.choices(
                CAPACITY_STATUSES,
                weights=[20, 65, 15],
                k=1,
            )[0]
        else:
            capacity_status = random.choices(
                CAPACITY_STATUSES,
                weights=[80, 18, 2],
                k=1,
            )[0]

        suitable_duties_flag = bool(
            return_to_work_plan_required_flag
            and capacity_status in ["Full Capacity", "Partial Capacity"]
            and random.random() < 0.85
        )

        days_lost_to_date = int(claim["days_lost_to_date"])

        case_review_due_date, case_review_completed_date = choose_review_dates(
            case_open_date=case_open_date,
            case_close_date=case_close_date,
            case_status=case_status,
            extract_date=extract_date,
        )

        records.append(
            {
                "source_case_id": make_id("IMC", case_index + 1),
                "case_number": make_case_number(case_index + 1),
                "source_incident_id": claim["source_incident_id"],
                "source_claim_id": claim["source_claim_id"],
                "source_worker_id": claim["source_worker_id"],
                "agency_source_code": claim["agency_source_code"],
                "business_unit_source_code": claim["business_unit_source_code"],
                "workplace_source_code": claim["workplace_source_code"],
                "case_open_date": case_open_date.isoformat(),
                "case_close_date": case_close_date.isoformat()
                if case_close_date
                else None,
                "case_status_raw": case_status,
                "case_type_raw": case_type,
                "initial_contact_date": initial_contact_date.isoformat(),
                "return_to_work_plan_required_flag": return_to_work_plan_required_flag,
                "return_to_work_plan_start_date": return_to_work_plan_start_date.isoformat()
                if return_to_work_plan_start_date
                else None,
                "return_to_work_goal_date": return_to_work_goal_date.isoformat()
                if return_to_work_goal_date
                else None,
                "actual_return_to_work_date": actual_return_to_work_date.isoformat()
                if actual_return_to_work_date
                else None,
                "capacity_status_raw": capacity_status,
                "suitable_duties_flag": suitable_duties_flag,
                "days_lost_to_date": days_lost_to_date,
                "case_review_due_date": case_review_due_date.isoformat(),
                "case_review_completed_date": case_review_completed_date.isoformat()
                if case_review_completed_date
                else None,
            }
        )

    df = pd.DataFrame(records)

    df["source_system"] = SOURCE_SYSTEMS["injury_management_cases"]
    df["extract_date"] = EXTRACT_DATE
    df["reporting_period"] = REPORTING_PERIOD
    df["source_file_name"] = build_extract_file_name(
        "injury_management_cases",
        REPORTING_PERIOD_TOKEN,
        EXTRACT_DATE_TOKEN,
    )

    return df
