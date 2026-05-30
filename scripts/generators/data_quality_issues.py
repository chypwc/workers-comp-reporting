"""Controlled data quality issue catalogue and seeding layer.

The base generators create a coherent synthetic world. This module then applies
a small number of deliberate hard quality issues to the raw Excel-style outputs.
That gives the SQL quality checks realistic findings without making the whole
dataset unusable.

The issues are applied after the base data has been generated and validated, so
the underlying relationships remain understandable and the defects are
intentional rather than accidental generator bugs.
"""

import pandas as pd


CONTROLLED_QUALITY_ISSUES = [
    {
        "issue_code": "INCIDENT_WITHOUT_CLAIM",
        "source_extract": "incident_extract",
        "issue_type": "Business scenario",
        "description": "Many incidents do not become workers' compensation claims.",
        "sql_check_area": "source completeness and claim linkage",
        "current_status": "Built into incident and claims generation",
    },
    {
        "issue_code": "OTHER_OR_UNCLEAR_INJURY_TYPE",
        "source_extract": "incident_extract",
        "issue_type": "Coding quality",
        "description": "Some incidents use a broad injury type requiring reporting mapping.",
        "sql_check_area": "injury type mapping",
        "current_status": "Built into incident generation",
    },
    {
        "issue_code": "REVERSED_PAYMENT",
        "source_extract": "claim_payments",
        "issue_type": "Transaction lifecycle",
        "description": "Some payment rows are reversals and must be handled in net payment reporting.",
        "sql_check_area": "payment sign and status checks",
        "current_status": "Built into payment generation",
    },
    {
        "issue_code": "RECOVERY_AMOUNT",
        "source_extract": "claim_payments",
        "issue_type": "Financial adjustment",
        "description": "Some payments include recoveries that reduce net claims cost.",
        "sql_check_area": "payment and ledger reconciliation",
        "current_status": "Built into payment and ledger generation",
    },
    {
        "issue_code": "OVERDUE_REPORTING_REQUEST",
        "source_extract": "reporting_requests",
        "issue_type": "Operational governance",
        "description": "Some reporting requests are overdue and should appear in obligation monitoring.",
        "sql_check_area": "request timeliness checks",
        "current_status": "Built into reporting request generation",
    },
    {
        "issue_code": "OVERDUE_REPORTING_OBLIGATION",
        "source_extract": "reporting_obligations",
        "issue_type": "Reporting obligation",
        "description": "Some obligations are overdue and require governance reporting.",
        "sql_check_area": "obligation status checks",
        "current_status": "Built into reporting obligation generation",
    },
    {
        "issue_code": "CONFORMANCE_BELOW_TARGET",
        "source_extract": "conformance_assessments",
        "issue_type": "Performance and assurance",
        "description": "Some conformance assessments do not meet target scores.",
        "sql_check_area": "performance and conformance reporting",
        "current_status": "Built into conformance generation",
    },
    {
        "issue_code": "OPTIONAL_HARD_DEFECT_LAYER",
        "source_extract": "multiple",
        "issue_type": "Controlled hard defect",
        "description": "Small deliberate layer for missing mandatory fields, unmapped codes, duplicate source rows, and invalid date sequences.",
        "sql_check_area": "data quality rule results",
        "current_status": "Applied to generated raw Excel outputs",
    },
]


def _first_indices(df: pd.DataFrame, condition, count: int):
    """Return a stable list of row indices matching a condition."""
    return df.loc[condition].head(count).index


def seed_incident_hard_quality_issues(incident_df: pd.DataFrame) -> pd.DataFrame:
    """Apply small, deliberate incident extract quality issues."""
    df = incident_df.copy()

    missing_workplace_indices = df.head(12).index
    df.loc[missing_workplace_indices, "workplace_source_code"] = None

    reported_before_incident_indices = df.iloc[12:20].index
    incident_dates = pd.to_datetime(
        df.loc[reported_before_incident_indices, "incident_date"]
    )
    df.loc[
        reported_before_incident_indices,
        "incident_reported_date",
    ] = (incident_dates - pd.Timedelta(days=1)).dt.strftime("%Y-%m-%d")

    unmapped_injury_indices = df.iloc[20:32].index
    df.loc[unmapped_injury_indices, "injury_type_raw"] = "Musculoskeletal strain - legacy"
    df.loc[unmapped_injury_indices, "psychological_physical_flag"] = "Physical"

    return df


def seed_claim_hard_quality_issues(claims_df: pd.DataFrame) -> pd.DataFrame:
    """Apply small, deliberate claims extract quality issues."""
    df = claims_df.copy()

    closed_missing_date_indices = _first_indices(
        df,
        df["claim_status_raw"] == "Closed",
        6,
    )
    df.loc[closed_missing_date_indices, "claim_closed_date"] = None

    accepted_before_lodgement_indices = _first_indices(
        df,
        df["claim_accepted_date"].notna(),
        5,
    )
    lodgement_dates = pd.to_datetime(
        df.loc[accepted_before_lodgement_indices, "claim_lodgement_date"]
    )
    df.loc[
        accepted_before_lodgement_indices,
        "claim_accepted_date",
    ] = (lodgement_dates - pd.Timedelta(days=1)).dt.strftime("%Y-%m-%d")

    unmapped_claim_type_indices = df.iloc[30:35].index
    df.loc[unmapped_claim_type_indices, "claim_type_raw"] = "Legacy manual claim type"

    return df


def seed_payment_hard_quality_issues(
    claim_payments_df: pd.DataFrame,
    claims_df: pd.DataFrame,
) -> pd.DataFrame:
    """Apply small, deliberate payment extract quality issues."""
    df = claim_payments_df.copy()

    duplicate_rows = df.head(5).copy()
    df = pd.concat([df, duplicate_rows], ignore_index=True)

    unmapped_payment_category_indices = df.iloc[20:30].index
    df.loc[
        unmapped_payment_category_indices,
        "payment_category_raw",
    ] = "Treatment - legacy code"

    claim_dates = claims_df[
        ["source_claim_id", "claim_lodgement_date"]
    ].drop_duplicates()

    payment_before_claim_indices = df.iloc[30:35].index
    payment_date_updates = (
        df.loc[payment_before_claim_indices, ["source_claim_id"]]
        .merge(claim_dates, on="source_claim_id", how="left")
    )
    invalid_payment_dates = (
        pd.to_datetime(payment_date_updates["claim_lodgement_date"])
        - pd.Timedelta(days=2)
    ).dt.strftime("%Y-%m-%d")

    df.loc[payment_before_claim_indices, "payment_date"] = invalid_payment_dates.values
    df.loc[payment_before_claim_indices, "posting_date"] = invalid_payment_dates.values

    return df


def seed_general_ledger_hard_quality_issues(
    general_ledger_df: pd.DataFrame,
) -> pd.DataFrame:
    """Apply small, deliberate finance ledger quality issues."""
    df = general_ledger_df.copy()

    unmapped_account_indices = _first_indices(
        df,
        df["account_code"] == "500100",
        4,
    )
    df.loc[unmapped_account_indices, "account_code"] = "599999"
    df.loc[
        unmapped_account_indices,
        "account_name_raw",
    ] = "Legacy suspense claims expense"

    return df


def seed_reporting_request_hard_quality_issues(
    reporting_requests_df: pd.DataFrame,
) -> pd.DataFrame:
    """Apply small, deliberate reporting request quality issues."""
    df = reporting_requests_df.copy()

    foi_indices = _first_indices(df, df["request_type_raw"] == "FOI-style", 3)
    df.loc[foi_indices, "disclosure_review_required_flag"] = False

    personal_info_indices = _first_indices(
        df,
        df["personal_information_requested_flag"],
        3,
    )
    df.loc[personal_info_indices, "disclosure_review_required_flag"] = False

    return df


def seed_reporting_obligation_hard_quality_issues(
    reporting_obligations_df: pd.DataFrame,
) -> pd.DataFrame:
    """Apply small, deliberate reporting obligation quality issues."""
    df = reporting_obligations_df.copy()

    submitted_indices = _first_indices(
        df,
        df["submission_status_raw"] == "Submitted",
        3,
    )
    df.loc[submitted_indices, "approval_status_raw"] = "Under Review"

    return df


def print_hard_quality_issue_summary(
    incident_df: pd.DataFrame,
    claims_df: pd.DataFrame,
    claim_payments_df: pd.DataFrame,
    general_ledger_df: pd.DataFrame,
    reporting_requests_df: pd.DataFrame,
    reporting_obligations_df: pd.DataFrame,
) -> None:
    """Print expected hard quality issue counts after seeding."""
    print("\nControlled hard data quality issue summary")
    print(
        "incidents missing workplace code:",
        incident_df["workplace_source_code"].isna().sum(),
    )
    print(
        "incidents reported before incident date:",
        (
            pd.to_datetime(incident_df["incident_reported_date"])
            < pd.to_datetime(incident_df["incident_date"])
        ).sum(),
    )
    print(
        "incidents with legacy injury type:",
        (incident_df["injury_type_raw"] == "Musculoskeletal strain - legacy").sum(),
    )
    print(
        "closed claims missing close date:",
        (
            (claims_df["claim_status_raw"] == "Closed")
            & claims_df["claim_closed_date"].isna()
        ).sum(),
    )
    print(
        "claims accepted before lodgement:",
        (
            pd.to_datetime(claims_df["claim_accepted_date"])
            < pd.to_datetime(claims_df["claim_lodgement_date"])
        ).sum(),
    )
    print(
        "duplicate payment source IDs:",
        claim_payments_df["source_payment_id"].duplicated().sum(),
    )
    print(
        "payments with legacy payment category:",
        (claim_payments_df["payment_category_raw"] == "Treatment - legacy code").sum(),
    )
    print(
        "ledger rows with unmapped account code:",
        (general_ledger_df["account_code"] == "599999").sum(),
    )
    print(
        "FOI-style requests without disclosure review:",
        (
            (reporting_requests_df["request_type_raw"] == "FOI-style")
            & (~reporting_requests_df["disclosure_review_required_flag"])
        ).sum(),
    )
    print(
        "submitted obligations still under review:",
        (
            (reporting_obligations_df["submission_status_raw"] == "Submitted")
            & (reporting_obligations_df["approval_status_raw"] == "Under Review")
        ).sum(),
    )


def get_controlled_quality_issue_catalogue():
    """Return the controlled data quality issue catalogue.

    Keeping this as a function makes it easy to export later as a worksheet,
    SQL seed table, or documentation table.
    """
    return CONTROLLED_QUALITY_ISSUES.copy()
