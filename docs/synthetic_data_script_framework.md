# Synthetic Data Script Framework

## Purpose

This document defines the recommended Python script structure for generating synthetic raw Excel extracts.

Because the project contains many Excel extracts, the data should not be generated in one large script. The generator should use a small modular framework so each data domain can be developed, tested, and explained separately.

## Recommended Approach

Use one main orchestration script and separate generator modules.

```text
scripts/
  generate_synthetic_data.py
  synthetic_config.py
  generators/
    __init__.py
    reference_data.py
    incidents.py
    claims.py
    injury_management.py
    payments.py
    finance.py
    valuation.py
    performance.py
    reporting_registers.py
    data_quality_issues.py
  utils/
    __init__.py
    dates.py
    ids.py
    excel_writer.py
    validation.py
```

## Script Responsibilities

| Script or module | Responsibility |
| --- | --- |
| `generate_synthetic_data.py` | Main orchestrator that runs the generation steps in the correct order |
| `synthetic_config.py` | Stores record counts, reporting period, extract date, random seed, file names, and output folders |
| `generators/reference_data.py` | Generates workers, agencies, business units, workplaces, and HR/FTE base data |
| `generators/incidents.py` | Generates incident records linked to workers and workplaces |
| `generators/claims.py` | Generates claims and claim status history linked to incidents and workers |
| `generators/injury_management.py` | Generates injury management and return-to-work fields linked to claims and workers |
| `generators/payments.py` | Generates claim payment transactions linked to claims |
| `generators/finance.py` | Generates finance ledger, budget, and investment income extracts |
| `generators/valuation.py` | Generates claim liability valuation rows by accident year, cohort, and component |
| `generators/performance.py` | Generates conformance assessment records |
| `generators/reporting_registers.py` | Generates reporting requests and reporting obligations |
| `generators/data_quality_issues.py` | Applies controlled quality issues after clean base data is generated |
| `utils/dates.py` | Date helper functions, such as financial year and reporting period logic |
| `utils/ids.py` | ID generation helpers |
| `utils/excel_writer.py` | Writes DataFrames to Excel files using the agreed naming convention |
| `utils/validation.py` | Lightweight pre-export checks before files are written |

## Generation Flow

The orchestrator should run modules in this order:

```text
1. Load configuration
2. Generate reference data
3. Generate HR/FTE data
4. Generate incidents
5. Generate claims
6. Generate claim status history
7. Generate injury management cases
8. Generate claim payments
9. Generate valuation rows
10. Generate finance ledger, budget, and investment income
11. Generate conformance assessments
12. Generate reporting requests and obligations
13. Apply controlled data quality issues
14. Run lightweight validation checks
15. Export Excel files to data/raw_excel/
```

## Shared Data Objects

Modules should pass shared synthetic data objects forward rather than regenerating IDs independently.

Example:

```text
reference_data -> incidents -> claims -> payments -> finance
```

The claims generator should use workers and incidents already created. The payments generator should use claims already created. The finance generator should use payment and valuation summaries so reconciliation is possible.

## Configuration Values

The configuration should include:

| Setting | Example |
| --- | --- |
| reporting period | `2025-06` |
| reporting period token | `202506` |
| extract date | `2025-07-03` |
| extract date token | `20250703` |
| random seed | `202506` |
| worker count | `3000` |
| incident count | `6000` |
| claim count | `2000` |
| payment count | `20000` |
| output folder | `data/raw_excel/` |

## Export Rule

Each generator should return data as DataFrames or structured tables. File writing should happen through a shared Excel writer utility so file names, folder paths, worksheet names, and metadata fields stay consistent.

## Validation Before Export

Before writing Excel files, the framework should check:

- required columns exist;
- key identifiers are unique where required;
- most foreign keys match expected parent records;
- date logic is mostly valid, except for intentional quality issues;
- source metadata fields are populated;
- file names follow the agreed convention;
- generated counts are close to the configured counts.

## Development Order

Build the framework in small steps:

1. Create configuration and folder constants.
2. Create ID and date helper functions.
3. Generate reference data.
4. Generate incidents.
5. Generate claims and claim status history.
6. Generate payments.
7. Generate valuation and finance extracts.
8. Generate governance and performance extracts.
9. Add controlled data quality issues.
10. Add lightweight validation and Excel export.

This allows each piece to be tested before moving to the next one.

## Portfolio Explanation

This framework demonstrates that the project treats synthetic data generation as a controlled data engineering process, not a one-off random data script.
