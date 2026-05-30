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
from scripts.utils.ids import make_id, make_request_reference


REQUEST_TYPES = [
    "FOI-style",
    "Regulatory",
    "Partner",
    "Finance",
    "Operational",
]

REQUESTER_TYPES = [
    "Internal",
    "External Partner",
    "Public Request",
    "National Body",
]

BUSINESS_AREAS = [
    "Claims Analytics",
    "Finance Reporting",
    "Injury Management",
    "Data Governance",
    "Scheme Performance",
]

REQUEST_PRIORITIES = ["Low", "Medium", "High", "Critical"]

DATA_SUMMARIES = [
    "Claims count by agency and injury type",
    "Lost-time incidents and return-to-work outcomes",
    "Claims payment and recovery summary",
    "De-identified worker compensation trend data",
    "Financial year claims expense support",
    "Outstanding liability summary by cohort",
]

OBLIGATION_TYPES = [
    "Financial reporting",
    "Regulatory submission",
    "Partner report",
    "National body submission",
    "Operational performance report",
]

FREQUENCIES = ["Monthly", "Quarterly", "Annual", "Ad hoc"]

RECIPIENTS = [
    "Internal Executive",
    "Treasury Finance Contact",
    "Regulatory Partner",
    "National Reporting Body",
    "Operational Governance Committee",
]


def choose_request_status(received_date, due_date, extract_date) -> str:
    """Choose request status based on due date and extract date."""
    if due_date < extract_date and random.random() < 0.20:
        return "Overdue"

    if due_date < extract_date:
        return random.choices(
            ["Completed", "In Progress"],
            weights=[85, 15],
            k=1,
        )[0]

    return random.choices(
        ["Received", "In Progress", "Completed"],
        weights=[25, 55, 20],
        k=1,
    )[0]


def choose_requester_type(request_type: str) -> str:
    """Choose requester type in a way that fits the request type."""
    if request_type == "FOI-style":
        return random.choices(
            ["Public Request", "External Partner"],
            weights=[85, 15],
            k=1,
        )[0]

    if request_type in ["Regulatory", "Partner"]:
        return random.choices(
            ["External Partner", "National Body", "Internal"],
            weights=[45, 35, 20],
            k=1,
        )[0]

    if request_type == "Finance":
        return random.choices(
            ["Internal", "External Partner"],
            weights=[85, 15],
            k=1,
        )[0]

    return random.choice(REQUESTER_TYPES)


def generate_reporting_requests(
    min_request_count: int,
    max_request_count: int,
) -> pd.DataFrame:
    """Generate a synthetic reporting request register."""
    extract_date = pd.to_datetime(EXTRACT_DATE).date()
    request_count = random.randint(min_request_count, max_request_count)
    records = []

    for row_index in range(request_count):
        request_type = random.choice(REQUEST_TYPES)
        received_date = add_days(extract_date, -random.randint(1, 90))
        due_date = add_days(received_date, random.choice([5, 10, 14, 20, 30, 45]))
        request_status = choose_request_status(received_date, due_date, extract_date)

        personal_information_requested_flag = bool(
            request_type == "FOI-style"
            or random.random() < 0.20
        )
        disclosure_review_required_flag = bool(
            personal_information_requested_flag
            or request_type == "FOI-style"
        )

        approved_for_release_flag = bool(
            request_status == "Completed"
            and (
                not disclosure_review_required_flag
                or random.random() < 0.90
            )
        )

        completed_date = None
        if request_status == "Completed":
            completed_date = add_days(
                received_date,
                random.randint(1, max((min(due_date, extract_date) - received_date).days, 1)),
            )

        records.append(
            {
                "source_request_id": make_id("REQ", row_index + 1),
                "request_reference": make_request_reference(row_index + 1),
                "request_received_date": received_date.isoformat(),
                "request_due_date": due_date.isoformat(),
                "request_type_raw": request_type,
                "requester_type_raw": choose_requester_type(request_type),
                "business_area_raw": random.choice(BUSINESS_AREAS),
                "request_status_raw": request_status,
                "priority_raw": random.choice(REQUEST_PRIORITIES),
                "data_required_summary": random.choice(DATA_SUMMARIES),
                "personal_information_requested_flag": personal_information_requested_flag,
                "disclosure_review_required_flag": disclosure_review_required_flag,
                "approved_for_release_flag": approved_for_release_flag,
                "completed_date": completed_date.isoformat() if completed_date else None,
            }
        )

    df = pd.DataFrame(records)

    df["source_system"] = SOURCE_SYSTEMS["reporting_requests"]
    df["extract_date"] = EXTRACT_DATE
    df["reporting_period"] = REPORTING_PERIOD
    df["source_file_name"] = build_extract_file_name(
        "reporting_requests",
        REPORTING_PERIOD_TOKEN,
        EXTRACT_DATE_TOKEN,
    )

    return df


def choose_obligation_status(due_date, extract_date) -> str:
    """Choose obligation submission status."""
    if due_date < extract_date:
        return random.choices(
            ["Submitted", "Overdue"],
            weights=[88, 12],
            k=1,
        )[0]

    return random.choices(
        ["Not Due", "Draft", "Under Review"],
        weights=[55, 25, 20],
        k=1,
    )[0]


def choose_submitted_date(due_date, extract_date):
    """Choose a submitted date that is close to due date and not after extract date."""
    valid_offsets = [
        offset
        for offset in [-5, -3, -1, 0, 1, 2]
        if add_days(due_date, offset) <= extract_date
    ]

    if not valid_offsets:
        return extract_date

    return add_days(due_date, random.choice(valid_offsets))


def generate_reporting_obligations(
    min_obligation_count: int,
    max_obligation_count: int,
) -> pd.DataFrame:
    """Generate a synthetic reporting obligations register."""
    extract_date = pd.to_datetime(EXTRACT_DATE).date()
    obligation_count = random.randint(min_obligation_count, max_obligation_count)
    records = []

    for row_index in range(obligation_count):
        obligation_type = random.choice(OBLIGATION_TYPES)
        frequency = random.choice(FREQUENCIES)
        due_date = add_days(extract_date, random.randint(-60, 90))
        submission_status = choose_obligation_status(due_date, extract_date)

        approval_required_flag = bool(
            obligation_type
            in [
                "Financial reporting",
                "Regulatory submission",
                "Partner report",
                "National body submission",
            ]
        )

        if submission_status == "Submitted":
            approval_status = "Approved" if approval_required_flag else "Not Required"
            submitted_date = choose_submitted_date(due_date, extract_date)
        elif approval_required_flag:
            approval_status = random.choice(["Draft", "Under Review"])
            submitted_date = None
        else:
            approval_status = "Not Required"
            submitted_date = None

        records.append(
            {
                "source_obligation_id": make_id("OBL", row_index + 1),
                "obligation_name": f"{frequency} {obligation_type}",
                "obligation_type_raw": obligation_type,
                "recipient_raw": random.choice(RECIPIENTS),
                "frequency_raw": frequency,
                "reporting_period": REPORTING_PERIOD,
                "due_date": due_date.isoformat(),
                "business_owner_raw": random.choice(
                    ["Claims Team", "Finance Team", "Data and Analytics Team"]
                ),
                "data_owner_raw": random.choice(
                    ["Claims Data Owner", "Finance Data Owner", "Scheme Data Owner"]
                ),
                "approval_required_flag": approval_required_flag,
                "approval_status_raw": approval_status,
                "submission_status_raw": submission_status,
                "submitted_date": submitted_date.isoformat() if submitted_date else None,
            }
        )

    df = pd.DataFrame(records)

    df["source_system"] = SOURCE_SYSTEMS["reporting_obligations"]
    df["extract_date"] = EXTRACT_DATE
    df["source_file_name"] = build_extract_file_name(
        "reporting_obligations",
        REPORTING_PERIOD_TOKEN,
        EXTRACT_DATE_TOKEN,
    )

    return df
