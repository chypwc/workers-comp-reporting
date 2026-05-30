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
from scripts.utils.ids import make_id


def build_status_events_for_claim(claim_row, claim_index: int) -> list[dict]:
    """Build a claim status timeline up to the extract date."""
    events = []

    extract_date = pd.to_datetime(EXTRACT_DATE).date()
    claim_lodgement_date = pd.to_datetime(claim_row["claim_lodgement_date"]).date()
    claim_accepted_date = (
        pd.to_datetime(claim_row["claim_accepted_date"]).date()
        if pd.notna(claim_row["claim_accepted_date"])
        else None
    )
    claim_closed_date = (
        pd.to_datetime(claim_row["claim_closed_date"]).date()
        if pd.notna(claim_row["claim_closed_date"])
        else None
    )

    current_status = claim_row["claim_status_raw"]
    liability_status = claim_row["liability_status_raw"]

    event_number = 1

    def append_event(status, event_date, reason):
        nonlocal event_number

        if event_date > extract_date:
            return

        events.append(
            {
                "source_claim_status_history_id": make_id(
                    "CSH",
                    claim_index * 10 + event_number,
                ),
                "source_claim_id": claim_row["source_claim_id"],
                "claim_number": claim_row["claim_number"],
                "status_effective_date": event_date.isoformat(),
                "claim_status_raw": status,
                "status_reason_raw": reason,
            }
        )
        event_number += 1

    append_event(
        "Lodged",
        claim_lodgement_date,
        "Initial claim lodged",
    )

    if liability_status == "Pending":
        if current_status == "Pending Liability Decision":
            pending_date = min(add_days(claim_lodgement_date, 1), extract_date)
            append_event(
                "Pending Liability Decision",
                pending_date,
                "Awaiting liability assessment",
            )

    elif liability_status == "Rejected":
        rejected_date = min(add_days(claim_lodgement_date, 14), extract_date)
        append_event(
            "Rejected",
            rejected_date,
            "Liability not accepted",
        )

    else:
        if claim_accepted_date:
            append_event(
                "Open",
                claim_accepted_date,
                "Liability accepted",
            )

        if current_status == "Active":
            active_base_date = claim_accepted_date or claim_lodgement_date
            active_date = min(add_days(active_base_date, 7), extract_date)
            append_event(
                "Active",
                active_date,
                "Claim actively managed",
            )

        if current_status == "Closed" and claim_closed_date:
            active_base_date = claim_accepted_date or claim_lodgement_date
            active_date = add_days(active_base_date, 7)

            if active_date < claim_closed_date:
                append_event(
                    "Active",
                    active_date,
                    "Claim actively managed",
                )

            append_event(
                "Closed",
                claim_closed_date,
                "Claim closed",
            )

    return events



def generate_claim_status_history(claims_df: pd.DataFrame) -> pd.DataFrame:
    """Generate status history rows from the current claim extract."""
    records = []

    for claim_index, claim_row in claims_df.reset_index(drop=True).iterrows():
        records.extend(build_status_events_for_claim(claim_row, claim_index + 1))

    df = pd.DataFrame(records)

    df["source_system"] = SOURCE_SYSTEMS["claim_status_history"]
    df["extract_date"] = EXTRACT_DATE
    df["reporting_period"] = REPORTING_PERIOD
    df["source_file_name"] = build_extract_file_name(
        "claim_status_history",
        REPORTING_PERIOD_TOKEN,
        EXTRACT_DATE_TOKEN,
    )

    return df
