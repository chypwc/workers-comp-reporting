# Annual-Report-Style Financial And Performance Pack

## Purpose

This companion note explains the Excel workbook:

```text
reports/excel_workpapers/Workers_Compensation_Financial_Performance_Pack_2025-06.xlsx
```

The workbook is a portfolio demonstration of an annual-report-style financial and performance pack for synthetic workers compensation data. It is built from curated SQL views in `WorkersCompReporting`, not directly from raw source extracts.

For a short user-facing guide to both the Excel workbook and Power BI report,
see `docs/how_to_use_reporting_outputs.md`.

## Reporting Period

| Item | Value |
| --- | --- |
| Reporting period | 2025-06 |
| Financial year | 2024-25 |
| Workbook status | Draft portfolio/interview demonstration |
| Refresh date | 2026-05-26 |
| Prepared by | Chien-Hsiang Yeh |

## Source SQL Layer

The workbook is sourced from:

```text
sql/08_reporting_queries/01_excel_financial_pack_queries.sql
```

The query script reads from curated views, including:

| Area | Curated source |
| --- | --- |
| Income and expenses | `dbo.vw_financial_income_expenses` |
| Assets and liabilities | `dbo.vw_financial_assets_liabilities` |
| Cash flows | `dbo.vw_financial_cash_flows` |
| Budget variance | `dbo.vw_financial_budget_variance` |
| Claims expense note | `dbo.vw_claims_expense_note` |
| Outstanding claims liability note | `dbo.vw_outstanding_claims_liability_note` |
| Actuarial reconciliation | `dbo.vw_actuarial_valuation_reconciliation` |
| Performance indicators | `dbo.vw_statement_of_performance` |
| Source reconciliation | `dbo.vw_source_reconciliation_summary` |
| Data quality | `dbo.vw_data_quality_summary` |
| Reporting obligations | `dbo.vw_reporting_obligation_status` |

## Workbook Structure

The workbook separates polished presentation tabs from source/workpaper tabs.

| Section | Tabs |
| --- | --- |
| Navigation and controls | `Cover`, `Version_Control`, `Executive_Summary`, `00_Control_Totals`, `01_Caveats` |
| Presentation summaries | `Financial_Statements`, `Financial_Notes`, `Performance_Summary`, `Governance_Summary` |
| Financial source/workpaper tabs | `02_Income_Expenses`, `03_Assets_Liabilities`, `04_Cash_Flows`, `05_Budget_Variance` |
| Financial note source/workpaper tabs | `06_Claims_Expense_Note`, `07_Outstanding_Claims_Liability`, `08_Actuarial_Reconciliation` |
| Performance and governance source/workpaper tabs | `09_Statement_of_Performance`, `10_Source_Reconciliation`, `11_Data_Quality`, `12_Reporting_Obligations` |

## Key Financial Results

Values below are shown in `$'000`.

| Metric | Value | Status | Comment |
| --- | ---: | --- | --- |
| Operating result | (31,801.66) | Review | Includes the legacy suspense review line. |
| Net asset / liability position | (54,910.03) | Reported | Driven by the outstanding claims liability. |
| Claims expense | 25,491.38 | Review | Claims expense note includes review/caveat lines. |
| Outstanding claims liability | 55,989.82 | Reported | Actuarial-support estimate only. |
| Major budget variance | 21,973.91 | Review | Claims expense actual exceeds budget. |

## Performance Highlights

| Indicator | Result | Status | Comment |
| --- | ---: | --- | --- |
| Claims management conformance rating | 79.17 | Below target | Target is 85.00. |
| Rehabilitation management conformance rating | 74.69 | Below target | Target is 85.00. |
| Return-to-work rate | 20.86% | Reported | No target set. |
| Average days lost | 28.98 | Reported | Days per lost-time claim. |
| Reporting obligations completed by due date | 66.67% | Reported | 18 of 27 due obligations submitted on time. |
| Serious injury incidence rate | 201.58 | Reported | Rate per 1,000 FTE, not a percentage. |

## Governance And Controls

| Control area | Result | Status | Comment |
| --- | ---: | --- | --- |
| Loaded source rows | 52,553 | Pass | Source and loaded row counts agree. |
| Unexpected data quality review records | 0 | Pass | No unexpected review records. |
| Expected data quality review records | 81,645 | Pass with caveats | Known synthetic and privacy-control review records. |
| Source reconciliation review categories | 1 | Review | Budget-to-actual reconciliation requires commentary. |
| Overdue reporting obligations | 3 | Review | Requires follow-up before stakeholder publication. |
| Approval control issues | 2 | Review | Submitted obligations still have approval-control issues. |

## Key Caveats

- The workbook uses synthetic data for portfolio demonstration.
- Amounts are annual-report-style analytical outputs, not audited financial statements.
- The outstanding claims liability outputs support actuarial-style reconciliation and learning only.
- The workbook does not perform certified actuarial valuation.
- Review flags identify rows needing explanation, caveat wording, or stakeholder follow-up before publication.
- Expected data quality review records represent known synthetic control scenarios and privacy governance controls.
- Unexpected data quality review records are zero in the validated workbook extracts.

## Review Notes

The workbook is ready as a draft Excel financial and performance pack. Remaining actions before treating it as a final deliverable are:

- final visual review of workbook formatting;
- confirm formulas still link to the intended source/workpaper tabs;
- confirm any manual commentary matches the latest SQL outputs;
- upload the reviewed workbook and this companion note to the reporting outputs location.
