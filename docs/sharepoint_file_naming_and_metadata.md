# SharePoint File Naming and Metadata

## Purpose

This document defines the file naming convention and SharePoint metadata rules for synthetic raw Excel extracts.

The convention supports traceability from SharePoint files to SQL load batches, quality checks, reconciliation outputs, Excel reporting packs, Power BI reports, and FOI-style controlled extracts.

## File Naming Convention

Use this format for raw Excel extracts:

```text
{extract_type}_{reporting_period_yyyymm}_{extract_date_yyyymmdd}.xlsx
```

Example:

```text
claims_extract_202506_20250703.xlsx
```

Meaning:

| Component | Example | Meaning |
| --- | --- | --- |
| `claims_extract` | `claims_extract` | Extract type |
| `202506` | `202506` | Reporting period, June 2025 |
| `20250703` | `20250703` | Extract date, 3 July 2025 |

## Reporting Period

The reporting period is the period the data is about.

Example:

```text
Reporting Period: 2025-06
```

This means the file contains data for the June 2025 reporting period or up to the June 2025 reporting cut-off.

## Extract Date

The extract date is the date the file was pulled or exported from the source system.

Example:

```text
Extract Date: 2025-07-03
```

This means the June 2025 data was exported on 3 July 2025.

The reporting period and extract date can be different. This is normal because source files are often extracted after month-end.

Example:

```text
claims_extract_202506_20250703.xlsx
```

This file is about June 2025 and was extracted on 3 July 2025.

If the same reporting period is extracted again later, the extract date should change:

```text
claims_extract_202506_20250703.xlsx
claims_extract_202506_20250710.xlsx
```

This allows late updates or corrections to be tracked.

## Recommended File Names

| SharePoint folder | File name |
| --- | --- |
| `01_Raw_Extracts/reference_data` | `worker_reference_202506_20250703.xlsx` |
| `01_Raw_Extracts/reference_data` | `agencies_workplaces_reference_202506_20250703.xlsx` |
| `01_Raw_Extracts/incidents` | `incident_extract_202506_20250703.xlsx` |
| `01_Raw_Extracts/injury_management` | `injury_management_cases_202506_20250703.xlsx` |
| `01_Raw_Extracts/claims` | `claims_extract_202506_20250703.xlsx` |
| `01_Raw_Extracts/claims` | `claim_status_history_202506_20250703.xlsx` |
| `01_Raw_Extracts/payments` | `claim_payments_202506_20250703.xlsx` |
| `01_Raw_Extracts/finance_ledger` | `general_ledger_202506_20250703.xlsx` |
| `01_Raw_Extracts/finance_ledger` | `investment_income_202506_20250703.xlsx` |
| `01_Raw_Extracts/budget` | `budget_extract_202506_20250703.xlsx` |
| `01_Raw_Extracts/valuation` | `claim_liability_valuation_202506_20250703.xlsx` |
| `01_Raw_Extracts/hr_fte` | `hr_fte_reference_202506_20250703.xlsx` |
| `01_Raw_Extracts/conformance` | `conformance_assessments_202506_20250703.xlsx` |
| `01_Raw_Extracts/reporting_requests` | `reporting_requests_202506_20250703.xlsx` |
| `01_Raw_Extracts/reporting_obligations` | `reporting_obligations_202506_20250703.xlsx` |

## SharePoint Metadata Columns

Use these metadata columns in the SharePoint document library:

| Column | Type | Example | Purpose |
| --- | --- | --- | --- |
| `Source System` | Choice or text | `Claims Admin System` | Identifies the simulated source system |
| `Extract Type` | Choice or text | `claims` | Identifies the extract category |
| `Reporting Period` | Text | `2025-06` | Human-readable reporting period |
| `Extract Date` | Date | `2025-07-03` | Date the file was exported |
| `Data Classification` | Choice | `Synthetic Sensitive` | Indicates handling sensitivity |
| `Load Status` | Choice | `Not Loaded` | Tracks whether SQL has loaded the file |

## Suggested Metadata Values

### Data Classification

```text
Synthetic
Synthetic Sensitive
Internal
Restricted
```

For this project, most raw claim, worker, incident, payment, and injury management extracts should use:

```text
Synthetic Sensitive
```

### Load Status

```text
Not Loaded
Loaded
Validated
Rejected
Archived
```

Newly uploaded raw extracts should usually start as:

```text
Not Loaded
```

## Source System Examples

| Extract type | Source System value |
| --- | --- |
| Worker reference | `HR System` |
| Agency and workplace reference | `Organisational Reference System` |
| Incidents | `WHS Incident System` |
| Injury management cases | `Injury Management System` |
| Claims | `Claims Admin System` |
| Claim status history | `Claims Admin System` |
| Claim payments | `Claims Payment System` |
| General ledger | `Finance System` |
| Investment income | `Finance System` |
| Budget | `Budget System` |
| Claim liability valuation | `Actuarial Valuation Workbook` |
| HR/FTE | `HR Workforce System` |
| Conformance assessments | `Assurance Register` |
| Reporting requests | `Reporting Request Register` |
| Reporting obligations | `Reporting Obligations Register` |

## Handling Rule

Raw files should not be manually edited after landing in SharePoint.

If a correction is needed, create a new version or upload a corrected file with a later extract date. SQL load tracking should record which file version was loaded.

## Upload and Metadata Workflow

After synthetic Excel extracts are generated locally, use this workflow:

```text
Generate Excel extract into data/raw_excel/
        |
        v
Upload file to the matching SharePoint raw extract folder
        |
        v
Update SharePoint metadata
        |
        v
Set Load Status to Not Loaded
        |
        v
Load file into SQL Server
        |
        v
Update Load Status to Loaded
        |
        v
Run SQL data quality and reconciliation checks
        |
        v
Update Load Status to Validated or Rejected
```

Metadata should be completed before SQL loading so each loaded file can be traced back to its source system, reporting period, extract date, classification, and load status.
