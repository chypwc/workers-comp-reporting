from pathlib import Path

RANDOM_SEED = 202506

REPORTING_PERIOD = "2025-06"
REPORTING_PERIOD_TOKEN = "202506"

EXTRACT_DATE = "2025-07-03"
EXTRACT_DATE_TOKEN = "20250703"

PROJECT_ROOT = Path(__file__).resolve().parents[1]
RAW_DATA_DIR = PROJECT_ROOT / "data" / "raw_excel"

RECORD_COUNTS = {
    "workers": 3000,
    "incidents": 6000,
    "claims": 2000,
    "claim_payments": 20000,
    "claim_status_history_min": 5000,
    "claim_status_history_max": 7000,
    "injury_management_cases_min": 1200,
    "injury_management_cases_max": 1500,
    "finance_ledger_min": 2500,
    "finance_ledger_max": 3500,
    "valuation_min": 150,
    "valuation_max": 250,
    "budget_min": 250,
    "budget_max": 400,
    "conformance_min": 20,
    "conformance_max": 80,
    "reporting_requests_min": 50,
    "reporting_requests_max": 120,
    "reporting_obligations_min": 30,
    "reporting_obligations_max": 80,
}

SOURCE_SYSTEMS = {
    "worker_reference": "HR System",
    "agencies_workplaces_reference": "Organisational Reference System",
    "incident_extract": "WHS Incident System",
    "injury_management_cases": "Injury Management System",
    "claims_extract": "Claims Admin System",
    "claim_status_history": "Claims Admin System",
    "claim_payments": "Claims Payment System",
    "general_ledger": "Finance System",
    "investment_income": "Finance System",
    "budget_extract": "Budget System",
    "claim_liability_valuation": "Actuarial Valuation Workbook",
    "hr_fte_reference": "HR Workforce System",
    "conformance_assessments": "Assurance Register",
    "reporting_requests": "Reporting Request Register",
    "reporting_obligations": "Reporting Obligations Register",
}
