# How To Use The Reporting Outputs

## Purpose

This one-page guide helps Excel and Power BI users navigate the portfolio outputs and understand what each output should, and should not, be used for.

The project uses synthetic data and is designed as a reporting portfolio demonstration.

## Start Here

| User need | Start with |
| --- | --- |
| Quick executive story | `docs/executive_briefing.md` |
| Financial working pack | `reports/excel_workpapers/Workers_Compensation_Financial_Performance_Pack_2025-06.xlsx` |
| Interactive dashboard | `powerbi/WorkersCompReportDashboard.pbix` or screenshots in `powerbi/screenshots/` |
| Privacy or FOI-style extract | `docs/foi_style_controlled_extract.md` |
| ML appendix | `docs/high_cost_claim_ml_extension.md` |
| Technical data lineage | `docs/transformation_logic.md` |

## Excel Financial And Performance Pack

Use the Excel workbook when you need finance-style tables, source totals, working-paper style checks, and caveats.

Recommended path through the workbook:

| Step | Tab or section | What to check |
| --- | --- | --- |
| 1 | `Cover` and `Version_Control` | Confirm reporting period, version, status, and source script. |
| 2 | `Executive_Summary` | Read the key financial, performance, and governance messages. |
| 3 | `Financial_Statements` | Review income and expenses, assets and liabilities, cash flows, and budget variance. |
| 4 | `Financial_Notes` | Review claims expense, outstanding claims liability, and actuarial-support reconciliation notes. |
| 5 | `Performance_Summary` | Review statement-of-performance indicators and below-target areas. |
| 6 | `Governance_Summary` | Review data quality, reconciliation, and reporting obligation caveats. |
| 7 | Source tabs | Trace summary values back to SQL-derived working tables if needed. |

Use Excel for:

- annual-report-style tables;
- financial working paper review;
- checking totals and caveats;
- preparing finance or governance commentary.

Do not use Excel for:

- direct claim management decisions;
- certified actuarial valuation;
- formal legal disclosure decisions;
- changing source data or SQL business logic.

## Power BI Report

Use Power BI when you need interactive management reporting and fast visual scanning.

Recommended path through the pages:

| Page | Use it for |
| --- | --- |
| Executive Overview | Leadership-level scan of claims, cost, return-to-work, and overdue obligations. |
| Claims Operations | Operational pressure by agency, injury type, lost-time claims, serious incidents, and claim status. |
| Financial Performance | Claim cost, high-cost claims, budget variance, and claims expense composition. |
| Governance & Controls | Load status, data quality, reconciliation checks, and reporting obligation controls. |
| ML Appendix - High-Cost Risk | Optional ranked review-prioritisation insight using model risk scores. |

Use Power BI for:

- interactive discussion;
- management reporting;
- identifying areas needing follow-up;
- comparing agencies, claim types, injury groups, and governance statuses.

Do not use Power BI for:

- formal financial statement production;
- direct worker or claim entitlement decisions;
- certified actuarial valuation;
- FOI release approval;
- replacing the source system of record.

## Interpreting Review Flags

Review flags are not automatic failures. They indicate that a row, group, or output needs explanation, validation, or stakeholder follow-up.

| Review area | Meaning |
| --- | --- |
| Data quality review | Known synthetic or control issue requiring visibility. |
| Reconciliation review | Difference or variance requiring explanation. |
| Reporting obligation review | Overdue, approval-control, or classification-review issue. |
| Financial review line | Mapped review account, budget variance, or claims expense caveat. |
| FOI disclosure caveat | Technical extract may be de-identified but still requires authorised release review. |
| ML review flag | Claim appears in the ranked review-prioritisation group; it is not a decision outcome. |

## Key Caveats For Users

- All outputs use synthetic data.
- Final reporting outputs trace to curated SQL views, not raw source tables.
- Financial outputs are annual-report-style demonstrations, not audited financial statements.
- Outstanding claims liability outputs are actuarial-support only.
- FOI-style outputs demonstrate technical suppression and de-identification, not legal release approval.
- ML scores support triage prioritisation only and do not replace claim manager judgement.

## Where To Find More Detail

| Topic | Document |
| --- | --- |
| Data transformation and curated views | `docs/transformation_logic.md` |
| Financial mappings | `docs/financial_statement_mapping.md` |
| Performance indicators | `docs/performance_indicator_methodology.md` |
| Reporting obligations | `docs/reporting_obligations_register.md` |
| Power BI design | `docs/powerbi_report_guide.md` |
| Public-sector framing | `docs/public_sector_context.md` |
