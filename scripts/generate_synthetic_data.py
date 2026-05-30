import random
import pandas as pd

from scripts.generators.incidents import generate_incident_extract
from scripts.generators.reference_data import (
    generate_agencies_workplaces_reference,
    generate_hr_fte_reference,
    generate_worker_reference,
)
from scripts.synthetic_config import (
    EXTRACT_DATE_TOKEN,
    RANDOM_SEED,
    RAW_DATA_DIR,
    RECORD_COUNTS,
    REPORTING_PERIOD_TOKEN,
)
from scripts.utils.excel_writer import write_excel_extract
from scripts.utils.validation import (
    require_not_empty,
    require_unique,
    validate_common_metadata,
)
from scripts.generators.claims import generate_claims_extract
from scripts.generators.claim_status_history import generate_claim_status_history
from scripts.generators.injury_management import generate_injury_management_cases
from scripts.generators.payments import generate_claim_payments
from scripts.generators.finance import (
    generate_general_ledger,
    generate_investment_income,
)
from scripts.generators.valuation import generate_claim_liability_valuation
from scripts.generators.budget import generate_budget_extract
from scripts.generators.conformance import generate_conformance_assessments
from scripts.generators.reporting_registers import (
    generate_reporting_obligations,
    generate_reporting_requests,
)
from scripts.generators.data_quality_issues import (
    print_hard_quality_issue_summary,
    seed_claim_hard_quality_issues,
    seed_general_ledger_hard_quality_issues,
    seed_incident_hard_quality_issues,
    seed_payment_hard_quality_issues,
    seed_reporting_obligation_hard_quality_issues,
    seed_reporting_request_hard_quality_issues,
)




def validate_reference_extracts(
    agencies_workplaces_df,
    worker_reference_df,
    hr_fte_df,
) -> None:
    """Run lightweight checks before exporting reference extracts."""
    require_not_empty(agencies_workplaces_df, "agencies_workplaces_reference")
    require_not_empty(worker_reference_df, "worker_reference")
    require_not_empty(hr_fte_df, "hr_fte_reference")

    require_unique(
        agencies_workplaces_df,
        "workplace_source_code",
        "agencies_workplaces_reference",
    )
    require_unique(worker_reference_df, "source_worker_id", "worker_reference")
    require_unique(hr_fte_df, "source_fte_id", "hr_fte_reference")

    validate_common_metadata(agencies_workplaces_df, "agencies_workplaces_reference")
    validate_common_metadata(worker_reference_df, "worker_reference")
    validate_common_metadata(hr_fte_df, "hr_fte_reference")


def validate_incident_extract(incident_df) -> None:
    """Run lightweight checks before exporting the incident extract."""
    require_not_empty(incident_df, "incident_extract")
    require_unique(incident_df, "source_incident_id", "incident_extract")
    validate_common_metadata(incident_df, "incident_extract")


def validate_claims_extract(claims_df) -> None:
    """Run lightweight checks before exporting the claims extract."""
    require_not_empty(claims_df, "claims_extract")
    require_unique(claims_df, "source_claim_id", "claims_extract")
    validate_common_metadata(claims_df, "claims_extract")


def validate_claim_status_history(
    claim_status_history_df,
    claims_df,
):
    """Print sanity checks for claim status history."""
    print("\nClaim status history checks")
    print("claim status history rows:", len(claim_status_history_df))
    print(
        "source_claim_status_history_id unique:",
        claim_status_history_df["source_claim_status_history_id"].is_unique,
    )

    missing_claims = (
        ~claim_status_history_df["source_claim_id"].isin(claims_df["source_claim_id"])
    ).sum()
    print("status history claims missing from claims extract:", missing_claims)

    claim_status_history_df["status_effective_date"] = pd.to_datetime(
        claim_status_history_df["status_effective_date"]
    )
    claim_status_history_df["extract_date"] = pd.to_datetime(
        claim_status_history_df["extract_date"]
    )

    future_status_events = (
        claim_status_history_df["status_effective_date"]
        > claim_status_history_df["extract_date"]
    ).sum()
    print("status events after extract date:", future_status_events)

    status_order = {
        "Lodged": 1,
        "Pending Liability Decision": 2,
        "Open": 3,
        "Active": 4,
        "Closed": 5,
        "Rejected": 5,
    }

    claim_status_history_df["status_order"] = claim_status_history_df[
        "claim_status_raw"
    ].map(status_order)

    latest_status = (
        claim_status_history_df.sort_values(
            ["source_claim_id", "status_effective_date", "status_order"],
            kind="stable",
        )
        .groupby("source_claim_id")
        .tail(1)[["source_claim_id", "claim_status_raw"]]
    )


    current_status = claims_df[["source_claim_id", "claim_status_raw"]]

    status_compare = latest_status.merge(
        current_status,
        on="source_claim_id",
        how="left",
        suffixes=("_history", "_claim"),
    )

    status_mismatches = (
        status_compare["claim_status_raw_history"]
        != status_compare["claim_status_raw_claim"]
    ).sum()
    print("latest history status mismatches current claim status:", status_mismatches)

    print("\nClaim status history status counts:")
    print(claim_status_history_df["claim_status_raw"].value_counts())


def validate_injury_management_cases(
    injury_management_df,
    claims_df,
):
    """Print sanity checks for injury management cases."""
    print("\nInjury management case checks")
    print("injury management rows:", len(injury_management_df))
    print(
        "source_case_id unique:",
        injury_management_df["source_case_id"].is_unique,
    )

    missing_claims = (
        ~injury_management_df["source_claim_id"].isin(claims_df["source_claim_id"])
    ).sum()
    print("injury management claims missing from claims extract:", missing_claims)

    injury_management_df["case_open_date"] = pd.to_datetime(
        injury_management_df["case_open_date"]
    )
    injury_management_df["case_close_date"] = pd.to_datetime(
        injury_management_df["case_close_date"]
    )
    injury_management_df["initial_contact_date"] = pd.to_datetime(
        injury_management_df["initial_contact_date"]
    )
    injury_management_df["return_to_work_plan_start_date"] = pd.to_datetime(
        injury_management_df["return_to_work_plan_start_date"]
    )
    injury_management_df["return_to_work_goal_date"] = pd.to_datetime(
        injury_management_df["return_to_work_goal_date"]
    )
    injury_management_df["actual_return_to_work_date"] = pd.to_datetime(
        injury_management_df["actual_return_to_work_date"]
    )
    injury_management_df["case_review_due_date"] = pd.to_datetime(
        injury_management_df["case_review_due_date"]
    )
    injury_management_df["case_review_completed_date"] = pd.to_datetime(
        injury_management_df["case_review_completed_date"]
    )
    injury_management_df["extract_date"] = pd.to_datetime(
        injury_management_df["extract_date"]
    )

    print(
        "case open date after extract date:",
        (injury_management_df["case_open_date"] > injury_management_df["extract_date"]).sum(),
    )
    print(
        "case close date before open date:",
        (
            injury_management_df["case_close_date"].notna()
            & (
                injury_management_df["case_close_date"]
                < injury_management_df["case_open_date"]
            )
        ).sum(),
    )
    print(
        "initial contact before case open date:",
        (
            injury_management_df["initial_contact_date"]
            < injury_management_df["case_open_date"]
        ).sum(),
    )
    print(
        "RTW plan required but missing plan start date:",
        (
            injury_management_df["return_to_work_plan_required_flag"]
            & injury_management_df["return_to_work_plan_start_date"].isna()
        ).sum(),
    )
    print(
        "RTW plan not required but plan start date present:",
        (
            ~injury_management_df["return_to_work_plan_required_flag"]
            & injury_management_df["return_to_work_plan_start_date"].notna()
        ).sum(),
    )
    print(
        "actual RTW date after extract date:",
        (
            injury_management_df["actual_return_to_work_date"].notna()
            & (
                injury_management_df["actual_return_to_work_date"]
                > injury_management_df["extract_date"]
            )
        ).sum(),
    )
    print(
        "review due date before case open date:",
        (
            injury_management_df["case_review_due_date"]
            < injury_management_df["case_open_date"]
        ).sum(),
    )
    print(
        "review completed before review due date:",
        (
            injury_management_df["case_review_completed_date"].notna()
            & (
                injury_management_df["case_review_completed_date"]
                < injury_management_df["case_review_due_date"]
            )
        ).sum(),
    )

    print("\nInjury management case status counts:")
    print(injury_management_df["case_status_raw"].value_counts())


def validate_claim_payments(
    claim_payments_df,
    claims_df,
):
    """Print sanity checks for claim payment transactions."""
    print("\nClaim payment checks")
    print("claim payment rows:", len(claim_payments_df))
    print(
        "source_payment_id unique:",
        claim_payments_df["source_payment_id"].is_unique,
    )

    missing_claims = (
        ~claim_payments_df["source_claim_id"].isin(claims_df["source_claim_id"])
    ).sum()
    print("payment claims missing from claims extract:", missing_claims)

    claim_payments_df["payment_date"] = pd.to_datetime(
        claim_payments_df["payment_date"]
    )
    claim_payments_df["posting_date"] = pd.to_datetime(
        claim_payments_df["posting_date"]
    )
    claim_payments_df["extract_date"] = pd.to_datetime(
        claim_payments_df["extract_date"]
    )

    claims_with_dates = claims_df.copy()
    claims_with_dates["claim_lodgement_date"] = pd.to_datetime(
        claims_with_dates["claim_lodgement_date"]
    )
    claims_with_dates["claim_accepted_date"] = pd.to_datetime(
        claims_with_dates["claim_accepted_date"]
    )

    payment_claim_check = claim_payments_df.merge(
        claims_with_dates[
            [
                "source_claim_id",
                "claim_lodgement_date",
                "claim_accepted_date",
                "liability_status_raw",
            ]
        ],
        on="source_claim_id",
        how="left",
    )

    print(
        "payments before claim lodgement:",
        (
            payment_claim_check["payment_date"]
            < payment_claim_check["claim_lodgement_date"]
        ).sum(),
    )
    print(
        "payments before claim accepted date:",
        (
            payment_claim_check["payment_date"]
            < payment_claim_check["claim_accepted_date"]
        ).sum(),
    )
    print(
        "payments after extract date:",
        (
            payment_claim_check["payment_date"]
            > payment_claim_check["extract_date"]
        ).sum(),
    )
    print(
        "posting date before payment date:",
        (
            payment_claim_check["posting_date"]
            < payment_claim_check["payment_date"]
        ).sum(),
    )
    print(
        "posting date after extract date:",
        (
            payment_claim_check["posting_date"]
            > payment_claim_check["extract_date"]
        ).sum(),
    )
    print(
        "payments linked to non-accepted claims:",
        (
            payment_claim_check["liability_status_raw"] != "Accepted"
        ).sum(),
    )
    print(
        "paid rows with negative payment amount:",
        (
            (claim_payments_df["payment_status_raw"] == "Paid")
            & (claim_payments_df["payment_amount"] < 0)
        ).sum(),
    )
    print(
        "reversed rows with positive payment amount:",
        (
            (claim_payments_df["payment_status_raw"] == "Reversed")
            & (claim_payments_df["payment_amount"] > 0)
        ).sum(),
    )
    print(
        "negative recovery amounts:",
        (claim_payments_df["recovery_amount"] < 0).sum(),
    )
    print(
        "recovery greater than payment amount on paid rows:",
        (
            (claim_payments_df["payment_status_raw"] == "Paid")
            & (
                claim_payments_df["recovery_amount"]
                > claim_payments_df["payment_amount"]
            )
        ).sum(),
    )

    print("\nPayment category counts:")
    print(claim_payments_df["payment_category_raw"].value_counts())

    print("\nPayment status counts:")
    print(claim_payments_df["payment_status_raw"].value_counts())

    print("\nPayment totals:")
    gross_payment_amount = round(claim_payments_df["payment_amount"].sum(), 2)
    recovery_amount = round(claim_payments_df["recovery_amount"].sum(), 2)
    net_payment_amount = round(
        (claim_payments_df["payment_amount"] - claim_payments_df["recovery_amount"]).sum(),
        2,
    )

    print("gross payment amount:", gross_payment_amount)
    print("recovery amount:", recovery_amount)
    print("net payment amount:", net_payment_amount)


def validate_general_ledger(
    general_ledger_df,
    claim_payments_df,
):
    """Print sanity and reconciliation checks for the finance ledger."""
    print("\nGeneral ledger checks")
    print("general ledger rows:", len(general_ledger_df))
    print(
        "source_gl_id unique:",
        general_ledger_df["source_gl_id"].is_unique,
    )

    general_ledger_df["posting_date"] = pd.to_datetime(
        general_ledger_df["posting_date"]
    )
    general_ledger_df["extract_date"] = pd.to_datetime(
        general_ledger_df["extract_date"]
    )
    claim_payments_df["posting_date"] = pd.to_datetime(
        claim_payments_df["posting_date"]
    )

    print(
        "ledger posting date after extract date:",
        (
            general_ledger_df["posting_date"]
            > general_ledger_df["extract_date"]
        ).sum(),
    )
    print(
        "debit/credit/net mismatches:",
        (
            (
                general_ledger_df["debit_amount"]
                - general_ledger_df["credit_amount"]
                - general_ledger_df["net_amount"]
            ).round(2)
            != 0
        ).sum(),
    )

    payment_total = round(claim_payments_df["payment_amount"].sum(), 2)
    recovery_total = round(claim_payments_df["recovery_amount"].sum(), 2)
    gst_total = round(claim_payments_df["gst_amount"].sum(), 2)

    ledger_claim_expense_total = round(
        general_ledger_df.loc[
            general_ledger_df["account_code"] == "500100",
            "net_amount",
        ].sum(),
        2,
    )
    ledger_recovery_total = round(
        -general_ledger_df.loc[
            general_ledger_df["account_code"] == "420200",
            "net_amount",
        ].sum(),
        2,
    )
    ledger_gst_total = round(
        general_ledger_df.loc[
            general_ledger_df["account_code"] == "110300",
            "net_amount",
        ].sum(),
        2,
    )

    print("\nPayment-to-ledger reconciliation")
    print("claim payment extract gross payments:", payment_total)
    print("ledger claims expense:", ledger_claim_expense_total)
    print("gross payment difference:", round(payment_total - ledger_claim_expense_total, 2))

    print("claim payment extract recoveries:", recovery_total)
    print("ledger recoveries:", ledger_recovery_total)
    print("recovery difference:", round(recovery_total - ledger_recovery_total, 2))

    print("claim payment extract GST:", gst_total)
    print("ledger GST:", ledger_gst_total)
    print("GST difference:", round(gst_total - ledger_gst_total, 2))

    print("\nGeneral ledger account totals:")
    print(
        general_ledger_df.groupby(
            ["account_code", "account_name_raw"],
            as_index=False,
        )["net_amount"]
        .sum()
        .sort_values("account_code")
    )


def validate_investment_income(investment_income_df):
    """Print sanity checks for investment income transactions."""
    print("\nInvestment income checks")
    print("investment income rows:", len(investment_income_df))
    print(
        "source_investment_id unique:",
        investment_income_df["source_investment_id"].is_unique,
    )

    investment_income_df["transaction_date"] = pd.to_datetime(
        investment_income_df["transaction_date"]
    )
    investment_income_df["posting_date"] = pd.to_datetime(
        investment_income_df["posting_date"]
    )
    investment_income_df["extract_date"] = pd.to_datetime(
        investment_income_df["extract_date"]
    )

    print(
        "posting date before transaction date:",
        (
            investment_income_df["posting_date"]
            < investment_income_df["transaction_date"]
        ).sum(),
    )
    print(
        "transaction date after extract date:",
        (
            investment_income_df["transaction_date"]
            > investment_income_df["extract_date"]
        ).sum(),
    )
    print(
        "posting date after extract date:",
        (
            investment_income_df["posting_date"]
            > investment_income_df["extract_date"]
        ).sum(),
    )
    print(
        "missing fund code:",
        investment_income_df["fund_code"].isna().sum(),
    )

    print("\nInvestment income category counts:")
    print(investment_income_df["income_category_raw"].value_counts())

    print("\nInvestment income totals:")
    print("income amount:", round(investment_income_df["income_amount"].sum(), 2))



def validate_claim_liability_valuation(
    valuation_df,
    claim_payments_df,
):
    """Print sanity and reconciliation checks for the valuation extract."""
    print("\nClaim liability valuation checks")
    print("valuation rows:", len(valuation_df))
    print(
        "source_valuation_id unique:",
        valuation_df["source_valuation_id"].is_unique,
    )

    valuation_df["valuation_date"] = pd.to_datetime(valuation_df["valuation_date"])
    valuation_df["extract_date"] = pd.to_datetime(valuation_df["extract_date"])

    print(
        "valuation date after extract date:",
        (valuation_df["valuation_date"] > valuation_df["extract_date"]).sum(),
    )
    print(
        "negative gross outstanding liability:",
        (valuation_df["gross_outstanding_liability"] < 0).sum(),
    )
    print(
        "negative expected recoveries:",
        (valuation_df["expected_recoveries"] < 0).sum(),
    )
    print(
        "negative net outstanding liability:",
        (valuation_df["net_outstanding_liability"] < 0).sum(),
    )
    print(
        "net liability calculation mismatches:",
        (
            (
                valuation_df["gross_outstanding_liability"]
                - valuation_df["expected_recoveries"]
                - valuation_df["net_outstanding_liability"]
            ).round(2)
            != 0
        ).sum(),
    )
    print(
        "opening net liability calculation mismatches:",
        (
            (
                valuation_df["opening_gross_outstanding_liability"]
                - valuation_df["opening_expected_recoveries"]
                - valuation_df["opening_net_outstanding_liability"]
            ).round(2)
            != 0
        ).sum(),
    )
    print(
        "movement net liability calculation mismatches:",
        (
            (
                valuation_df["net_outstanding_liability"]
                - valuation_df["opening_net_outstanding_liability"]
                - valuation_df["movement_net_outstanding_liability"]
            ).round(2)
            != 0
        ).sum(),
    )

    payment_total = round(
        (claim_payments_df["payment_amount"] - claim_payments_df["recovery_amount"]).sum(),
        2,
    )
    valuation_paid_total = round(valuation_df["paid_claims_amount"].sum(), 2)

    print("\nPayment-to-valuation reconciliation")
    print("claim payment extract net paid:", payment_total)
    print("valuation paid claims amount:", valuation_paid_total)
    print("paid claims difference:", round(payment_total - valuation_paid_total, 2))

    print("\nValuation totals")
    print(
        "opening net outstanding liability:",
        round(valuation_df["opening_net_outstanding_liability"].sum(), 2),
    )
    print(
        "gross outstanding liability:",
        round(valuation_df["gross_outstanding_liability"].sum(), 2),
    )
    print(
        "expected recoveries:",
        round(valuation_df["expected_recoveries"].sum(), 2),
    )
    print(
        "net outstanding liability:",
        round(valuation_df["net_outstanding_liability"].sum(), 2),
    )
    print(
        "movement net outstanding liability:",
        round(valuation_df["movement_net_outstanding_liability"].sum(), 2),
    )

    print("\nValuation component totals:")
    print(
        valuation_df.groupby(
            "liability_component_raw",
            as_index=False,
        )[
            [
                "paid_claims_amount",
                "opening_net_outstanding_liability",
                "gross_outstanding_liability",
                "expected_recoveries",
                "net_outstanding_liability",
                "movement_net_outstanding_liability",
            ]
        ]
        .sum()
        .sort_values("liability_component_raw")
    )

def validate_budget_extract(
    budget_df,
    general_ledger_df,
):
    """Print sanity and actual-vs-budget checks."""
    print("\nBudget extract checks")
    print("budget rows:", len(budget_df))
    print(
        "source_budget_id unique:",
        budget_df["source_budget_id"].is_unique,
    )

    join_keys = [
        "financial_year",
        "period",
        "account_code",
        "cost_centre_code",
        "agency_source_code",
        "business_unit_source_code",
        "fund_code",
    ]

    actual_base = (
        general_ledger_df.groupby(
            join_keys,
            as_index=False,
        )
        .agg(actual_net_amount=("net_amount", "sum"))
    )

    budget_compare = budget_df.merge(
        actual_base,
        on=join_keys,
        how="left",
    )

    print(
        "budget rows missing matching actual structure:",
        budget_compare["actual_net_amount"].isna().sum(),
    )
    print(
        "zero budget amounts:",
        (budget_df["budget_amount"] == 0).sum(),
    )

    print("\nActual-vs-budget totals")
    print("actual net amount:", round(budget_compare["actual_net_amount"].sum(), 2))
    print("budget amount:", round(budget_compare["budget_amount"].sum(), 2))
    print(
        "variance actual minus budget:",
        round(
            budget_compare["actual_net_amount"].sum()
            - budget_compare["budget_amount"].sum(),
            2,
        ),
    )

    print("\nBudget account totals:")
    print(
        budget_df.groupby(
            ["account_code", "account_name_raw"],
            as_index=False,
        )["budget_amount"]
        .sum()
        .sort_values("account_code")
    )


def generate_reference_extracts():
    """Generate reference extracts first because later extracts depend on them."""
    agencies_workplaces_df = generate_agencies_workplaces_reference()
    worker_reference_df = generate_worker_reference(
        agencies_workplaces_df=agencies_workplaces_df,
        worker_count=RECORD_COUNTS["workers"],
    )
    hr_fte_df = generate_hr_fte_reference(worker_reference_df)

    validate_reference_extracts(
        agencies_workplaces_df=agencies_workplaces_df,
        worker_reference_df=worker_reference_df,
        hr_fte_df=hr_fte_df,
    )

    write_excel_extract(
        df=agencies_workplaces_df,
        output_dir=RAW_DATA_DIR,
        sharepoint_subfolder="reference_data",
        extract_type="agencies_workplaces_reference",
        reporting_period_token=REPORTING_PERIOD_TOKEN,
        extract_date_token=EXTRACT_DATE_TOKEN,
    )
    write_excel_extract(
        df=worker_reference_df,
        output_dir=RAW_DATA_DIR,
        sharepoint_subfolder="reference_data",
        extract_type="worker_reference",
        reporting_period_token=REPORTING_PERIOD_TOKEN,
        extract_date_token=EXTRACT_DATE_TOKEN,
    )
    write_excel_extract(
        df=hr_fte_df,
        output_dir=RAW_DATA_DIR,
        sharepoint_subfolder="hr_fte",
        extract_type="hr_fte_reference",
        reporting_period_token=REPORTING_PERIOD_TOKEN,
        extract_date_token=EXTRACT_DATE_TOKEN,
    )

    # Return these DataFrames so later generators can reuse the same synthetic world.
    return agencies_workplaces_df, worker_reference_df, hr_fte_df


def validate_conformance_assessments(
    conformance_df,
    agencies_workplaces_df,
):
    """Print sanity checks for conformance assessments."""
    print("\nConformance assessment checks")
    print("conformance rows:", len(conformance_df))
    print(
        "source_assessment_id unique:",
        conformance_df["source_assessment_id"].is_unique,
    )

    known_agencies = set(agencies_workplaces_df["agency_source_code"])
    missing_agencies = (
        ~conformance_df["agency_source_code"].isin(known_agencies)
    ).sum()
    print("assessment agencies missing from reference:", missing_agencies)

    conformance_df["assessment_date"] = pd.to_datetime(
        conformance_df["assessment_date"]
    )
    conformance_df["extract_date"] = pd.to_datetime(
        conformance_df["extract_date"]
    )

    print(
        "assessment date after extract date:",
        (conformance_df["assessment_date"] > conformance_df["extract_date"]).sum(),
    )
    print(
        "scores below 0:",
        (conformance_df["conformance_score"] < 0).sum(),
    )
    print(
        "scores above 100:",
        (conformance_df["conformance_score"] > 100).sum(),
    )
    print(
        "target scores below 0:",
        (conformance_df["target_score"] < 0).sum(),
    )
    print(
        "target scores above 100:",
        (conformance_df["target_score"] > 100).sum(),
    )

    meets_mismatch = (
        (conformance_df["conformance_score"] >= conformance_df["target_score"])
        & (conformance_df["conformance_rating_raw"] != "Meets")
    ).sum()

    partial_mismatch = (
        (conformance_df["conformance_score"] < conformance_df["target_score"])
        & (
            conformance_df["conformance_score"]
            >= conformance_df["target_score"] - 15
        )
        & (conformance_df["conformance_rating_raw"] != "Partially Meets")
    ).sum()

    does_not_meet_mismatch = (
        (
            conformance_df["conformance_score"]
            < conformance_df["target_score"] - 15
        )
        & (conformance_df["conformance_rating_raw"] != "Does Not Meet")
    ).sum()

    print("Meets rating mismatches:", meets_mismatch)
    print("Partially Meets rating mismatches:", partial_mismatch)
    print("Does Not Meet rating mismatches:", does_not_meet_mismatch)

    print("\nConformance rating counts:")
    print(conformance_df["conformance_rating_raw"].value_counts())

    print("\nAssessment type counts:")
    print(conformance_df["assessment_type"].value_counts())


def validate_reporting_requests(reporting_requests_df):
    """Print sanity checks for reporting requests."""
    print("\nReporting request checks")
    print("reporting request rows:", len(reporting_requests_df))
    print(
        "source_request_id unique:",
        reporting_requests_df["source_request_id"].is_unique,
    )
    print(
        "request_reference unique:",
        reporting_requests_df["request_reference"].is_unique,
    )

    reporting_requests_df["request_received_date"] = pd.to_datetime(
        reporting_requests_df["request_received_date"]
    )
    reporting_requests_df["request_due_date"] = pd.to_datetime(
        reporting_requests_df["request_due_date"]
    )
    reporting_requests_df["completed_date"] = pd.to_datetime(
        reporting_requests_df["completed_date"]
    )
    reporting_requests_df["extract_date"] = pd.to_datetime(
        reporting_requests_df["extract_date"]
    )

    print(
        "request due date before received date:",
        (
            reporting_requests_df["request_due_date"]
            < reporting_requests_df["request_received_date"]
        ).sum(),
    )
    print(
        "request received date after extract date:",
        (
            reporting_requests_df["request_received_date"]
            > reporting_requests_df["extract_date"]
        ).sum(),
    )
    print(
        "completed date before received date:",
        (
            reporting_requests_df["completed_date"].notna()
            & (
                reporting_requests_df["completed_date"]
                < reporting_requests_df["request_received_date"]
            )
        ).sum(),
    )
    print(
        "completed date after extract date:",
        (
            reporting_requests_df["completed_date"].notna()
            & (
                reporting_requests_df["completed_date"]
                > reporting_requests_df["extract_date"]
            )
        ).sum(),
    )
    print(
        "FOI-style requests without disclosure review:",
        (
            (reporting_requests_df["request_type_raw"] == "FOI-style")
            & (~reporting_requests_df["disclosure_review_required_flag"])
        ).sum(),
    )
    print(
        "personal information requested without disclosure review:",
        (
            reporting_requests_df["personal_information_requested_flag"]
            & (~reporting_requests_df["disclosure_review_required_flag"])
        ).sum(),
    )
    print(
        "approved for release but not completed:",
        (
            reporting_requests_df["approved_for_release_flag"]
            & (reporting_requests_df["request_status_raw"] != "Completed")
        ).sum(),
    )

    print("\nReporting request type counts:")
    print(reporting_requests_df["request_type_raw"].value_counts())

    print("\nReporting request status counts:")
    print(reporting_requests_df["request_status_raw"].value_counts())


def validate_reporting_obligations(reporting_obligations_df):
    """Print sanity checks for reporting obligations."""
    print("\nReporting obligation checks")
    print("reporting obligation rows:", len(reporting_obligations_df))
    print(
        "source_obligation_id unique:",
        reporting_obligations_df["source_obligation_id"].is_unique,
    )

    reporting_obligations_df["due_date"] = pd.to_datetime(
        reporting_obligations_df["due_date"]
    )
    reporting_obligations_df["submitted_date"] = pd.to_datetime(
        reporting_obligations_df["submitted_date"]
    )
    reporting_obligations_df["extract_date"] = pd.to_datetime(
        reporting_obligations_df["extract_date"]
    )

    print(
        "submitted date after extract date:",
        (
            reporting_obligations_df["submitted_date"].notna()
            & (
                reporting_obligations_df["submitted_date"]
                > reporting_obligations_df["extract_date"]
            )
        ).sum(),
    )
    print(
        "submitted status with missing submitted date:",
        (
            (reporting_obligations_df["submission_status_raw"] == "Submitted")
            & reporting_obligations_df["submitted_date"].isna()
        ).sum(),
    )
    print(
        "non-submitted status with submitted date:",
        (
            (reporting_obligations_df["submission_status_raw"] != "Submitted")
            & reporting_obligations_df["submitted_date"].notna()
        ).sum(),
    )
    print(
        "approval required but marked not required:",
        (
            reporting_obligations_df["approval_required_flag"]
            & (reporting_obligations_df["approval_status_raw"] == "Not Required")
        ).sum(),
    )

    print("\nReporting obligation type counts:")
    print(reporting_obligations_df["obligation_type_raw"].value_counts())

    print("\nReporting obligation submission status counts:")
    print(reporting_obligations_df["submission_status_raw"].value_counts())



def generate_operational_extracts(worker_reference_df, agencies_workplaces_df) -> None:
    """Generate operational extracts linked to the reference data."""
    incident_df = generate_incident_extract(
        worker_reference_df=worker_reference_df,
        incident_count=RECORD_COUNTS["incidents"],
    )

    validate_incident_extract(incident_df)
    incident_export_df = seed_incident_hard_quality_issues(incident_df)

    write_excel_extract(
        df=incident_export_df,
        output_dir=RAW_DATA_DIR,
        sharepoint_subfolder="incidents",
        extract_type="incident_extract",
        reporting_period_token=REPORTING_PERIOD_TOKEN,
        extract_date_token=EXTRACT_DATE_TOKEN,
    )

    claims_df = generate_claims_extract(
        incident_df=incident_df,
        claim_count=RECORD_COUNTS["claims"],
    )

    validate_claims_extract(claims_df)
    claims_export_df = seed_claim_hard_quality_issues(claims_df)

    write_excel_extract(
        df=claims_export_df,
        output_dir=RAW_DATA_DIR,
        sharepoint_subfolder="claims",
        extract_type="claims_extract",
        reporting_period_token=REPORTING_PERIOD_TOKEN,
        extract_date_token=EXTRACT_DATE_TOKEN,
    )

    claim_status_history_df = generate_claim_status_history(claims_df)
    validate_claim_status_history(claim_status_history_df, claims_df)
    write_excel_extract(
        df=claim_status_history_df,
        output_dir=RAW_DATA_DIR,
        sharepoint_subfolder="claims",
        extract_type="claim_status_history",
        reporting_period_token=REPORTING_PERIOD_TOKEN,
        extract_date_token=EXTRACT_DATE_TOKEN,
    )

    injury_management_df = generate_injury_management_cases(
        claims_df=claims_df,
        min_case_count=RECORD_COUNTS["injury_management_cases_min"],
        max_case_count=RECORD_COUNTS["injury_management_cases_max"],
    )

    validate_injury_management_cases(injury_management_df, claims_df)

    write_excel_extract(
        df=injury_management_df,
        output_dir=RAW_DATA_DIR,
        sharepoint_subfolder="injury_management",
        extract_type="injury_management_cases",
        reporting_period_token=REPORTING_PERIOD_TOKEN,
        extract_date_token=EXTRACT_DATE_TOKEN,
    )

    claim_payments_df = generate_claim_payments(
        claims_df=claims_df,
        payment_count=RECORD_COUNTS["claim_payments"],
    )

    validate_claim_payments(claim_payments_df, claims_df)
    claim_payments_export_df = seed_payment_hard_quality_issues(
        claim_payments_df,
        claims_df,
    )

    write_excel_extract(
        df=claim_payments_export_df,
        output_dir=RAW_DATA_DIR,
        sharepoint_subfolder="payments",
        extract_type="claim_payments",
        reporting_period_token=REPORTING_PERIOD_TOKEN,
        extract_date_token=EXTRACT_DATE_TOKEN,
    )

    general_ledger_df = generate_general_ledger(
        claim_payments_df=claim_payments_df,
        min_admin_rows=RECORD_COUNTS["finance_ledger_min"],
        max_admin_rows=RECORD_COUNTS["finance_ledger_max"],
    )

    validate_general_ledger(general_ledger_df, claim_payments_df)
    general_ledger_export_df = seed_general_ledger_hard_quality_issues(
        general_ledger_df
    )

    write_excel_extract(
        df=general_ledger_export_df,
        output_dir=RAW_DATA_DIR,
        sharepoint_subfolder="finance_ledger",
        extract_type="general_ledger",
        reporting_period_token=REPORTING_PERIOD_TOKEN,
        extract_date_token=EXTRACT_DATE_TOKEN,
    )

    investment_income_df = generate_investment_income()

    validate_investment_income(investment_income_df)

    write_excel_extract(
        df=investment_income_df,
        output_dir=RAW_DATA_DIR,
        sharepoint_subfolder="finance_ledger",
        extract_type="investment_income",
        reporting_period_token=REPORTING_PERIOD_TOKEN,
        extract_date_token=EXTRACT_DATE_TOKEN,
    )



    valuation_df = generate_claim_liability_valuation(
        claims_df=claims_df,
        claim_payments_df=claim_payments_df,
        incident_df=incident_df,
    )

    validate_claim_liability_valuation(valuation_df, claim_payments_df)

    write_excel_extract(
        df=valuation_df,
        output_dir=RAW_DATA_DIR,
        sharepoint_subfolder="valuation",
        extract_type="claim_liability_valuation",
        reporting_period_token=REPORTING_PERIOD_TOKEN,
        extract_date_token=EXTRACT_DATE_TOKEN,
    )

    budget_df = generate_budget_extract(general_ledger_df)

    validate_budget_extract(budget_df, general_ledger_df)

    write_excel_extract(
        df=budget_df,
        output_dir=RAW_DATA_DIR,
        sharepoint_subfolder="budget",
        extract_type="budget_extract",
        reporting_period_token=REPORTING_PERIOD_TOKEN,
        extract_date_token=EXTRACT_DATE_TOKEN,
    )

    conformance_df = generate_conformance_assessments(
        agencies_workplaces_df=agencies_workplaces_df,
        min_assessment_count=RECORD_COUNTS["conformance_min"],
        max_assessment_count=RECORD_COUNTS["conformance_max"],
    )

    validate_conformance_assessments(conformance_df, agencies_workplaces_df)

    write_excel_extract(
        df=conformance_df,
        output_dir=RAW_DATA_DIR,
        sharepoint_subfolder="conformance",
        extract_type="conformance_assessments",
        reporting_period_token=REPORTING_PERIOD_TOKEN,
        extract_date_token=EXTRACT_DATE_TOKEN,
    )

    reporting_requests_df = generate_reporting_requests(
        min_request_count=RECORD_COUNTS["reporting_requests_min"],
        max_request_count=RECORD_COUNTS["reporting_requests_max"],
    )

    validate_reporting_requests(reporting_requests_df)
    reporting_requests_export_df = seed_reporting_request_hard_quality_issues(
        reporting_requests_df
    )

    write_excel_extract(
        df=reporting_requests_export_df,
        output_dir=RAW_DATA_DIR,
        sharepoint_subfolder="reporting_requests",
        extract_type="reporting_requests",
        reporting_period_token=REPORTING_PERIOD_TOKEN,
        extract_date_token=EXTRACT_DATE_TOKEN,
    )

    reporting_obligations_df = generate_reporting_obligations(
        min_obligation_count=RECORD_COUNTS["reporting_obligations_min"],
        max_obligation_count=RECORD_COUNTS["reporting_obligations_max"],
    )

    validate_reporting_obligations(reporting_obligations_df)
    reporting_obligations_export_df = seed_reporting_obligation_hard_quality_issues(
        reporting_obligations_df
    )

    write_excel_extract(
        df=reporting_obligations_export_df,
        output_dir=RAW_DATA_DIR,
        sharepoint_subfolder="reporting_obligations",
        extract_type="reporting_obligations",
        reporting_period_token=REPORTING_PERIOD_TOKEN,
        extract_date_token=EXTRACT_DATE_TOKEN,
    )

    print_hard_quality_issue_summary(
        incident_export_df,
        claims_export_df,
        claim_payments_export_df,
        general_ledger_export_df,
        reporting_requests_export_df,
        reporting_obligations_export_df,
    )




def main() -> None:
    """Run the synthetic data generation workflow."""
    random.seed(RANDOM_SEED)

    agencies_workplaces_df, worker_reference_df, _ = generate_reference_extracts()
    generate_operational_extracts(worker_reference_df, agencies_workplaces_df)



if __name__ == "__main__":
    main()
