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
from scripts.utils.ids import make_id


CLAIMS_PAYMENT_ACCOUNT = ("500100", "Claims Expense")
RECOVERY_ACCOUNT = ("420200", "Claims Related Recoveries")
GST_ACCOUNT = ("110300", "Net GST Receivable")
ADMIN_ACCOUNTS = [
    ("510100", "Claims Administration Expense"),
    ("510200", "Injury Management Expense"),
    ("510300", "Actuarial and Professional Services"),
]


def make_journal_id(row_number: int) -> str:
    """Create a simple finance journal identifier."""
    return f"JNL-{row_number:07d}"


def make_cost_centre_code(agency_source_code: str, business_unit_source_code: str) -> str:
    """Create a finance-like cost centre code from agency and business unit."""
    return f"CC-{agency_source_code}-{business_unit_source_code}"


def financial_year_from_period(period: str) -> str:
    """Return the Australian financial year label for a YYYY-MM accounting period."""
    year, month = period.split("-")
    year = int(year)
    month = int(month)

    if month >= 7:
        return f"{year}-{str(year + 1)[-2:]}"

    return f"{year - 1}-{str(year)[-2:]}"


def build_ledger_row(
    row_number: int,
    posting_date,
    period: str,
    agency_source_code: str,
    business_unit_source_code: str,
    account_code: str,
    account_name_raw: str,
    net_amount: float,
    transaction_description: str,
) -> dict:
    """Build one general ledger transaction row."""
    if net_amount >= 0:
        debit_amount = round(net_amount, 2)
        credit_amount = 0.00
    else:
        debit_amount = 0.00
        credit_amount = round(abs(net_amount), 2)

    return {
        "source_gl_id": make_id("GL", row_number),
        "journal_id": make_journal_id(row_number),
        "financial_year": financial_year_from_period(period),
        "account_code": account_code,
        "account_name_raw": account_name_raw,
        "cost_centre_code": make_cost_centre_code(
            agency_source_code,
            business_unit_source_code,
        ),
        "agency_source_code": agency_source_code,
        "business_unit_source_code": business_unit_source_code,
        "fund_code": "UEF",
        "posting_date": posting_date.isoformat(),
        "period": period,
        "debit_amount": debit_amount,
        "credit_amount": credit_amount,
        "net_amount": round(net_amount, 2),
        "transaction_description": transaction_description,
    }


def generate_general_ledger(
    claim_payments_df: pd.DataFrame,
    min_admin_rows: int,
    max_admin_rows: int,
) -> pd.DataFrame:
    """Generate finance ledger postings from claim payments plus admin expenses."""
    records = []
    row_number = 1

    claim_payments_df = claim_payments_df.copy()
    claim_payments_df["posting_date"] = pd.to_datetime(
        claim_payments_df["posting_date"]
    ).dt.date

    grouped_payments = (
        claim_payments_df.groupby(
            [
                "posting_date",
                "agency_source_code",
                "business_unit_source_code",
            ],
            as_index=False,
        )
        .agg(
            payment_amount=("payment_amount", "sum"),
            recovery_amount=("recovery_amount", "sum"),
            gst_amount=("gst_amount", "sum"),
        )
    )

    for _, row in grouped_payments.iterrows():
        if row["payment_amount"] != 0:
            records.append(
                build_ledger_row(
                    row_number=row_number,
                    posting_date=row["posting_date"],
                    period=REPORTING_PERIOD,
                    agency_source_code=row["agency_source_code"],
                    business_unit_source_code=row["business_unit_source_code"],
                    account_code=CLAIMS_PAYMENT_ACCOUNT[0],
                    account_name_raw=CLAIMS_PAYMENT_ACCOUNT[1],
                    net_amount=row["payment_amount"],
                    transaction_description="Claims payment batch posting",
                )
            )
            row_number += 1

        if row["recovery_amount"] != 0:
            records.append(
                build_ledger_row(
                    row_number=row_number,
                    posting_date=row["posting_date"],
                    period=REPORTING_PERIOD,
                    agency_source_code=row["agency_source_code"],
                    business_unit_source_code=row["business_unit_source_code"],
                    account_code=RECOVERY_ACCOUNT[0],
                    account_name_raw=RECOVERY_ACCOUNT[1],
                    net_amount=-row["recovery_amount"],
                    transaction_description="Claims recovery posting",
                )
            )
            row_number += 1

        if row["gst_amount"] != 0:
            records.append(
                build_ledger_row(
                    row_number=row_number,
                    posting_date=row["posting_date"],
                    period=REPORTING_PERIOD,
                    agency_source_code=row["agency_source_code"],
                    business_unit_source_code=row["business_unit_source_code"],
                    account_code=GST_ACCOUNT[0],
                    account_name_raw=GST_ACCOUNT[1],
                    net_amount=row["gst_amount"],
                    transaction_description="GST receivable on claims payments",
                )
            )
            row_number += 1

    admin_row_count = random.randint(min_admin_rows, max_admin_rows)

    agency_business_units = (
        claim_payments_df[
            ["agency_source_code", "business_unit_source_code"]
        ]
        .drop_duplicates()
        .to_dict("records")
    )

    for _ in range(admin_row_count):
        account_code, account_name = random.choice(ADMIN_ACCOUNTS)
        agency_row = random.choice(agency_business_units)

        posting_date = pd.to_datetime(EXTRACT_DATE).date()
        amount = round(random.lognormvariate(7.4, 0.5), 2)

        records.append(
            build_ledger_row(
                row_number=row_number,
                posting_date=posting_date,
                period=REPORTING_PERIOD,
                agency_source_code=agency_row["agency_source_code"],
                business_unit_source_code=agency_row["business_unit_source_code"],
                account_code=account_code,
                account_name_raw=account_name,
                net_amount=amount,
                transaction_description="Monthly scheme administration posting",
            )
        )
        row_number += 1

    df = pd.DataFrame(records)

    df["source_system"] = SOURCE_SYSTEMS["general_ledger"]
    df["extract_date"] = EXTRACT_DATE
    df["reporting_period"] = REPORTING_PERIOD
    df["source_file_name"] = build_extract_file_name(
        "general_ledger",
        REPORTING_PERIOD_TOKEN,
        EXTRACT_DATE_TOKEN,
    )

    return df


INVESTMENT_ACCOUNTS = [
    ("430100", "Bank Interest Income", "Bank Interest"),
    ("430200", "Investment Interest Income", "Investment Interest"),
    ("430300", "Distribution Income", "Distribution Income"),
]


def generate_investment_income(
    min_income_rows: int = 20,
    max_income_rows: int = 40,
) -> pd.DataFrame:
    """Generate investment income transactions for the reporting period."""
    extract_date = pd.to_datetime(EXTRACT_DATE).date()
    reporting_period_end_date = pd.to_datetime("2025-06-30").date()

    income_row_count = random.randint(min_income_rows, max_income_rows)
    records = []

    for row_index in range(income_row_count):
        account_code, account_name, income_category = random.choice(
            INVESTMENT_ACCOUNTS
        )

        transaction_date = pd.to_datetime(
            random.choice(
                [
                    "2025-06-05",
                    "2025-06-12",
                    "2025-06-19",
                    "2025-06-26",
                    "2025-06-30",
                ]
            )
        ).date()

        valid_posting_lags = [
            lag
            for lag in [0, 0, 1, 2, 3]
            if transaction_date <= reporting_period_end_date
            and add_days(transaction_date, lag) <= extract_date
        ]

        posting_lag = random.choice(valid_posting_lags) if valid_posting_lags else 0
        posting_date = add_days(transaction_date, posting_lag)

        income_amount = round(random.lognormvariate(8.1, 0.5), 2)

        if random.random() < 0.03:
            income_amount = -round(income_amount * random.uniform(0.20, 0.80), 2)

        records.append(
            {
                "source_investment_id": make_id("INV", row_index + 1),
                "financial_year": financial_year_from_period(REPORTING_PERIOD),
                "period": REPORTING_PERIOD,
                "transaction_date": transaction_date.isoformat(),
                "posting_date": posting_date.isoformat(),
                "investment_account_code": account_code,
                "investment_account_name_raw": account_name,
                "income_category_raw": income_category,
                "income_amount": income_amount,
                "fund_code": "UEF",
            }
        )

    df = pd.DataFrame(records)

    df["source_system"] = SOURCE_SYSTEMS["investment_income"]
    df["extract_date"] = EXTRACT_DATE
    df["reporting_period"] = REPORTING_PERIOD
    df["source_file_name"] = build_extract_file_name(
        "investment_income",
        REPORTING_PERIOD_TOKEN,
        EXTRACT_DATE_TOKEN,
    )

    return df
