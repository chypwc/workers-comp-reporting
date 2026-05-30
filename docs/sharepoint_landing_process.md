# SharePoint Landing Process

## Purpose

This document describes how SharePoint fits into the production-style data workflow.

In a real government reporting environment, raw Excel extracts may be received into a controlled SharePoint document library before they are loaded into SQL Server. SharePoint acts as the governed file landing area. It is not the analytical database and it is not the final reporting layer.

In this local portfolio project, the `data/raw_excel/` folder simulates the SharePoint raw extract area.

## Production-Style Workflow

```text
Source systems
        |
        v
Scheduled or manual Excel extracts
        |
        v
Controlled SharePoint document library
        |
        v
SQL Server ingestion
        |
        v
Staging, standardisation, quality checks, reconciliation
        |
        v
Curated reporting views
```

## Recommended SharePoint Library Structure

```text
Workers Compensation Reporting/
  01_Raw_Extracts/
    incidents/
    injury_management/
    claims/
    payments/
    finance_ledger/
    budget/
    valuation/
    hr_fte/
    conformance/
    reporting_requests/
    reporting_obligations/
  02_Load_Logs/
  03_Validated_Extracts/
  04_Reporting_Outputs/
```

## Local Simulation

```text
data/
  raw_excel/
  landing_log/
  processed/
```

| SharePoint folder | Local simulation | Purpose |
| --- | --- | --- |
| `01_Raw_Extracts/` | `data/raw_excel/` | Stores raw Excel extracts exactly as received |
| `02_Load_Logs/` | `data/landing_log/` | Stores file receipt and load tracking information |
| `03_Validated_Extracts/` | `data/processed/` | Stores validated or processed outputs if needed |
| `04_Reporting_Outputs/` | `reports/`, `powerbi/` | Stores final reporting artifacts |

## File Naming Convention

Use a consistent naming convention so files can be traced through SQL load batches.

```text
<source>_<extract_type>_<reporting_period>_<extract_date>.xlsx
```

Examples:

```text
claims_claim_extract_2025Q4_2025-07-05.xlsx
payments_claim_payments_2025Q4_2025-07-05.xlsx
finance_trial_balance_2025FY_2025-07-10.xlsx
valuation_claim_liability_2025FY_2025-07-12.xlsx
```

## SharePoint Learning Checklist

- [ ] Understand the difference between a SharePoint site, document library, folder, and file.
- [ ] Learn how version history works for files.
- [ ] Learn how permissions can be restricted for a document library or folder.
- [ ] Learn how metadata columns can describe files, such as reporting period, source system, and extract type.
- [ ] Learn how SharePoint can support controlled file receipt without becoming the reporting database.
- [ ] Learn how SQL or Power Query could ingest files from SharePoint in a future-state workflow.

## Governance Notes

- Raw files should not be manually edited after receipt.
- If a source team corrects a file, the corrected file should be saved as a new version or new dated extract.
- SQL load metadata should record the source file name, extract date, reporting period, and load timestamp.
- Access to sensitive claim-related extracts should be restricted.
- External or FOI-style reporting outputs should not be stored with raw sensitive extracts.
