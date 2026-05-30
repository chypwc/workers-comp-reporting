import random

import pandas as pd

from scripts.synthetic_config import (
    EXTRACT_DATE,
    EXTRACT_DATE_TOKEN,
    REPORTING_PERIOD,
    REPORTING_PERIOD_TOKEN,
    SOURCE_SYSTEMS,
)
from scripts.utils.dates import add_days, financial_year_from_date
from scripts.utils.excel_writer import build_extract_file_name
from scripts.utils.ids import make_id


PAYMENT_CATEGORIES = [
    "Medical",
    "Weekly Compensation",
    "Rehabilitation",
    "Legal",
    "Common Law Settlement",
    "Other",
]

PAYMENT_STATUSES = ["Paid", "Reversed"]


def choose_payment_category(claim_row) -> str:
    """Choose payment category based on claim type and severity."""
    if claim_row["claim_type_raw"] == "Common Law":
        if not claim_row["lost_time_flag"]:
            return random.choices(
                PAYMENT_CATEGORIES,
                weights=[40, 0, 10, 30, 15, 5],
                k=1,
            )[0]

        return random.choices(
            PAYMENT_CATEGORIES,
            weights=[25, 25, 10, 20, 15, 5],
            k=1,
        )[0]

    if claim_row["lost_time_flag"]:
        return random.choices(
            PAYMENT_CATEGORIES,
            weights=[30, 45, 15, 5, 0, 5],
            k=1,
        )[0]

    return random.choices(
        PAYMENT_CATEGORIES,
        weights=[80, 0, 10, 3, 0, 7],
        k=1,
    )[0]


def choose_payment_amount(payment_type: str, claim_row) -> float:
    """Choose payment amount using broad workers compensation payment patterns."""
    if payment_type == "Medical":
        amount = random.lognormvariate(6.2, 0.7)
    elif payment_type == "Weekly Compensation":
        amount = random.lognormvariate(7.0, 0.6)
    elif payment_type == "Rehabilitation":
        amount = random.lognormvariate(6.6, 0.6)
    elif payment_type == "Legal":
        amount = random.lognormvariate(7.4, 0.7)
    elif payment_type == "Common Law Settlement":
        amount = random.lognormvariate(10.2, 0.7)
    else:
        amount = random.lognormvariate(5.7, 0.8)

    if claim_row["psychological_physical_flag"] == "Psychological":
        amount *= random.uniform(1.05, 1.35)

    if claim_row["days_lost_to_date"] >= 45:
        amount *= random.uniform(1.10, 1.50)

    return round(max(amount, 50), 2)


def calculate_payment_count_weight(claim_row) -> float:
    """Estimate how many payment transactions a claim is likely to have."""
    weight = 1.0

    if claim_row["liability_status_raw"] != "Accepted":
        return 0.0

    if claim_row["lost_time_flag"]:
        weight += 2.5
    if claim_row["claim_type_raw"] == "Common Law":
        weight += 3.0
    if claim_row["psychological_physical_flag"] == "Psychological":
        weight += 1.5
    if claim_row["claim_status_raw"] == "Active":
        weight += 1.0
    if claim_row["claim_status_raw"] == "Closed":
        weight += 0.5
    if claim_row["days_lost_to_date"] >= 45:
        weight += 1.5

    return weight


def choose_recovery_amount(payment_category: str, payment_amount: float) -> float:
    """Choose a recovery amount related to the payment transaction."""
    if payment_amount <= 0:
        return 0.00

    recovery_probability = {
        "Medical": 0.03,
        "Weekly Compensation": 0.02,
        "Rehabilitation": 0.02,
        "Legal": 0.08,
        "Common Law Settlement": 0.12,
        "Other": 0.01,
    }[payment_category]

    if random.random() > recovery_probability:
        return 0.00

    return round(payment_amount * random.uniform(0.05, 0.45), 2)


def choose_posting_date(payment_date, extract_date):
    """Choose finance posting date, allowing a short processing lag."""
    valid_lags = [
        lag for lag in [0, 0, 0, 1, 1, 2, 3, 5] if add_days(payment_date, lag) <= extract_date
    ]

    if not valid_lags:
        return extract_date

    return add_days(payment_date, random.choice(valid_lags))


def generate_claim_payments(
    claims_df: pd.DataFrame,
    payment_count: int,
) -> pd.DataFrame:
    """Generate claim payment transactions linked to accepted claims."""
    extract_date = pd.to_datetime(EXTRACT_DATE).date()
    reporting_period_end_date = pd.to_datetime("2025-06-30").date()

    claims_with_dates = claims_df.copy()
    claims_with_dates["claim_accepted_date_parsed"] = pd.to_datetime(
        claims_with_dates["claim_accepted_date"]
    )

    payment_candidates = claims_with_dates[
        (claims_with_dates["liability_status_raw"] == "Accepted")
        & (
            claims_with_dates["claim_accepted_date_parsed"].dt.date
            <= reporting_period_end_date
        )
    ].copy()
    payment_candidates["payment_weight"] = payment_candidates.apply(
        calculate_payment_count_weight,
        axis=1,
    )

    selected_claims = payment_candidates.sample(
        n=payment_count,
        weights="payment_weight",
        replace=True,
    ).reset_index(drop=True)

    records = []

    for payment_index, claim in selected_claims.iterrows():
        claim_lodgement_date = pd.to_datetime(claim["claim_lodgement_date"]).date()
        claim_accepted_date = pd.to_datetime(claim["claim_accepted_date"]).date()
        claim_closed_date = (
            pd.to_datetime(claim["claim_closed_date"]).date()
            if pd.notna(claim["claim_closed_date"])
            else None
        )

        payment_start_date = max(claim_lodgement_date, claim_accepted_date)
        payment_end_date = reporting_period_end_date

        if claim_closed_date:
            payment_end_date = min(payment_end_date, add_days(claim_closed_date, 30))

        payment_end_date = max(payment_start_date, payment_end_date)

        payment_date = add_days(
            payment_start_date,
            random.randint(0, max((payment_end_date - payment_start_date).days, 0)),
        )

        posting_date = choose_posting_date(payment_date, extract_date)

        payment_category = choose_payment_category(claim)
        payment_amount = choose_payment_amount(payment_category, claim)

        payment_status = random.choices(
            PAYMENT_STATUSES,
            weights=[98, 2],
            k=1,
        )[0]

        if payment_status == "Reversed":
            payment_amount = -payment_amount

        recovery_amount = choose_recovery_amount(payment_category, payment_amount)

        records.append(
            {
                "source_payment_id": make_id("PAY", payment_index + 1),
                "source_claim_id": claim["source_claim_id"],
                "claim_number": claim["claim_number"],
                "source_worker_id": claim["source_worker_id"],
                "agency_source_code": claim["agency_source_code"],
                "business_unit_source_code": claim["business_unit_source_code"],
                "workplace_source_code": claim["workplace_source_code"],
                "payment_date": payment_date.isoformat(),
                "posting_date": posting_date.isoformat(),
                "payment_category_raw": payment_category,
                "payment_status_raw": payment_status,
                "payment_amount": payment_amount,
                "recovery_amount": recovery_amount,
                "gst_amount": round(payment_amount * 0.10, 2)
                if payment_category in ["Medical", "Rehabilitation", "Legal", "Other"]
                else 0.00,
                "financial_year": financial_year_from_date(payment_date),
            }
        )

    df = pd.DataFrame(records)

    df["source_system"] = SOURCE_SYSTEMS["claim_payments"]
    df["extract_date"] = EXTRACT_DATE
    df["reporting_period"] = REPORTING_PERIOD
    df["source_file_name"] = build_extract_file_name(
        "claim_payments",
        REPORTING_PERIOD_TOKEN,
        EXTRACT_DATE_TOKEN,
    )

    return df
