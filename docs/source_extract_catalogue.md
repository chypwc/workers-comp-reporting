# Source Extract Catalogue

## Purpose

This document describes the synthetic raw Excel extracts used in the project.

The extracts simulate files received by a Work Safety Group-style data and analytics team from operational, finance, HR, actuarial-support, and reporting request systems. These files are treated as source-system exports and are loaded into SQL Server for staging, standardisation, data quality checks, reconciliation, and reporting.

The raw extracts should look like practical government reporting inputs, not final report-ready tables.

In a production-style workflow, these Excel extracts would land in a controlled SharePoint document library. In this local project, the `data/raw_excel/` folder simulates that SharePoint landing area.

## Source Extract Summary

| Extract | Simulated source system | Main purpose | Final reporting use |
| --- | --- | --- | --- |
| Worker reference extract | HR or workforce system | Provides synthetic worker reference details and employment attributes | Privacy-aware linking, claim analysis, workforce denominator checks |
| Agency and business unit reference extract | HR or organisational reference system | Provides agency, division, and business unit structure | Agency-level reporting, Power BI filters, financial and operational grouping |
| Workplace reference extract | WHS or organisational reference system | Provides workplace location and workplace type | Incident and claims analysis by workplace |
| Incident extract | WHS incident system | Provides work-related incident records | Incident trends, serious injury indicators, claim linkage |
| Injury management case extract | Injury management system | Provides injury management case records and support activity | Case monitoring, return-to-work reporting |
| Workers' compensation claim extract | Claims administration system | Provides claim records, claim type, status, and key dates | Operational claims reporting, claim lifecycle analysis |
| Claim status history extract | Claims administration system | Provides claim status changes over time | Claim lifecycle reporting and ageing analysis |
| Claim payment transaction extract | Claims payment or accounts payable system | Provides claim payment transactions | Financial reporting, payment trends, claims cost analysis |
| Return-to-work plan extract | Injury management or case management system | Provides return-to-work milestones and outcomes | Return-to-work performance reporting |
| Finance ledger or trial balance extract | Finance system | Provides finance transactions or trial balance lines | Annual-report-style financial statements and reconciliation |
| Budget extract | Budget or finance system | Provides budget by account, cost centre, fund, and period | Budget versus actual reporting |
| Investment income extract | Finance or bank reporting system | Provides interest or investment income records | Financial reporting and income analysis |
| Claim liability valuation extract | Actuarial-support workbook or valuation extract | Provides outstanding claims liability estimates by valuation period and cohort | Outstanding claims liability note and actuarial-support reconciliation |
| HR/FTE reference extract | HR or workforce system | Provides FTE denominator data | Serious injury incidence rate and performance indicators |
| Conformance assessment extract | Audit, assurance, or scheme management process | Provides rehabilitation and claims management conformance results | Statement of performance |
| Reporting request register extract | Team register or SharePoint list | Tracks operational, partner, regulatory, and FOI-style requests | Reporting obligation monitoring and FOI-style extract example |
| Reporting obligation register extract | Team register or governance register | Tracks recurring reporting obligations, due dates, owners, and status | Data provision planning and deadline monitoring |

## Common Source Metadata

Each raw extract should include or be loaded with the following metadata:

| Field | Purpose |
| --- | --- |
| `source_system` | Name of the simulated source system |
| `source_file_name` | Name of the Excel file received |
| `sharepoint_folder` | Production SharePoint folder where the file would land |
| `worksheet_name` | Name of the worksheet loaded |
| `extract_date` | Date the source extract was produced |
| `reporting_period` | Reporting period covered by the extract |
| `load_batch_id` | Identifier for the SQL load batch |
| `loaded_at` | Timestamp when the extract was loaded into SQL |

## Realistic Source Issues To Simulate

The synthetic extracts should include realistic issues that a Data and Analytics Officer may need to detect and resolve:

- inconsistent agency or workplace names;
- source codes requiring mapping to reporting categories;
- missing mandatory fields;
- duplicate records;
- amended records;
- reversed or cancelled payments;
- late-arriving records;
- backdated transactions;
- records crossing financial years;
- claim records without matching payment records;
- payment records without valid claim references;
- finance ledger lines requiring mapping to financial statement lines;
- valuation totals requiring reconciliation to finance reporting lines;
- sensitive fields that must not appear in external extracts.

## Source Handling Principles

- Raw extracts are received into the controlled SharePoint landing area in the production-style workflow.
- The local `data/raw_excel/` folder simulates the SharePoint raw extract area.
- Raw extracts are not edited manually after generation or receipt.
- Raw source values are preserved in raw tables.
- Standardisation happens in SQL staging and conformed tables.
- Reporting outputs use curated SQL views or marts, not raw source tables.
- Direct worker identifiers are excluded from external and FOI-style outputs.
- All claim-level data is synthetic, but handled as if sensitive.
