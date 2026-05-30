from pathlib import Path
import os

# Project Paths
PROJECT_ROOT = Path(__file__).resolve().parents[2]

DATA_OUTPUT_DIR = PROJECT_ROOT / "data" / "analysis_outputs"
MODEL_OUTPUT_DIR = DATA_OUTPUT_DIR / "high_cost_claim_model"

MODEL_COMPARISON_PATH = MODEL_OUTPUT_DIR / "model_comparison.csv"
BEST_MODEL_METRICS_PATH = MODEL_OUTPUT_DIR / "best_model_metrics.csv"
FEATURE_IMPORTANCE_PATH = MODEL_OUTPUT_DIR / "feature_importance.csv"
SCORED_CLAIMS_PATH = MODEL_OUTPUT_DIR / "scored_claims.csv"
TRAIN_TEST_PROFILE_PATH = MODEL_OUTPUT_DIR / "train_test_profile.csv"

# SQL Source Settings
SQL_SERVER = os.getenv("WC_SQL_SERVER", "EIGEN")
SQL_DATABASE = os.getenv("WC_SQL_DATABASE", "WorkersCompReporting")
SQL_SCHEMA = "dbo"
SQL_VIEW = "vw_high_cost_claim_model_dataset"

SQL_OBJECT_NAME = f"{SQL_SCHEMA}.{SQL_VIEW}"

# SQL Connection String
ODBC_DRIVER = os.getenv("WC_ODBC_DRIVER", "ODBC Driver 18 for SQL Server")

# For this portfolio project, hardcoding the default password is acceptable because it is local synthetic data.
SQL_USERNAME = os.getenv("WC_SQL_USERNAME", "pbi_reader")
SQL_PASSWORD = os.getenv("WC_SQL_PASSWORD", "powerbi")

SQL_CONNECTION_STRING = (
    f"DRIVER={{{ODBC_DRIVER}}};"
    f"SERVER={SQL_SERVER};"
    f"DATABASE={SQL_DATABASE};"
    f"UID={SQL_USERNAME};"
    f"PWD={SQL_PASSWORD};"
    "TrustServerCertificate=yes;"
)


# Target And Identifier Columns
TARGET_COLUMN = "target_high_cost_claim_flag"

RECORD_ID_COLUMNS = [
    "model_row_number",
    "reporting_period",
]


# Production-Conservative Feature Set
CATEGORICAL_FEATURES = [
    "agency_reporting_name",
    "business_unit_reporting_name",
    "workplace_region",
    "workplace_type",
    "claim_type_group",
    "injury_type_group",
    "psychological_physical_group",
    "report_lag_band",
]

BINARY_FEATURES = [
    "serious_incident_flag",
    "lost_time_flag",
]

FEATURE_COLUMNS = CATEGORICAL_FEATURES + BINARY_FEATURES

# Governance / Profiling Columns
PROFILE_COLUMNS = [
    "model_record_review_required_flag",
]

# Training Settings
RANDOM_SEED = 12958
TEST_SIZE = 0.2
CV_FOLDS = 5
SCORING_METRIC = "average_precision"


# Model Parameter Grids

MODEL_PARAM_GRIDS = {
    "logistic_regression": {
        "classifier__C": [0.1, 1.0, 10.0],                  # reularisation strength
        "classifier__class_weight": [None, "balanced"],     # balanced: give more weight to the minority class, 
                                                            # high-cost claims, because they are only 10% of rows
    },
    "decision_tree": {
        "classifier__max_depth": [3, 5, 8, None],           
        "classifier__min_samples_leaf": [10, 25, 50],       # Minimum rows required in each final leaf
        "classifier__class_weight": [None, "balanced"],     
    },
    "random_forest": {
        "classifier__n_estimators": [100, 300],             # Number of trees in the forest.
        "classifier__max_depth": [5, 10, None],
        "classifier__min_samples_leaf": [5, 20],
        "classifier__class_weight": [None, "balanced"],
    },
    "xgboost": {
        "classifier__n_estimators": [100, 300],
        "classifier__max_depth": [3, 5],
        "classifier__learning_rate": [0.05, 0.1],
        "classifier__subsample": [0.8, 1.0],                # Fraction of rows used for each tree. 1.0: uses all rows
    },
}


# Validation Helper
def ensure_output_dirs() -> None:
    MODEL_OUTPUT_DIR.mkdir(parents=True, exist_ok=True)


def get_source_query() -> str:
    return f"SELECT * FROM {SQL_OBJECT_NAME};"