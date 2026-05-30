# Workers Compensation Reporting Portfolio

## Overview

This project is an end-to-end workers compensation reporting portfolio built with synthetic data. It demonstrates how raw operational, financial, governance, and reporting extracts can be brought under control, transformed in SQL Server, validated, and published into stakeholder-ready outputs.

The portfolio is designed to show practical capability in:

- SQL data modelling, staging, mapping, integration, reconciliation, and curated reporting views;
- Excel annual-report-style financial and performance reporting;
- Power BI reporting through Dataflow Gen1 and an on-premises gateway;
- data quality, reporting obligation, reconciliation, and privacy controls;
- FOI-style de-identified extract design with small-count suppression;
- an optional machine learning appendix for high-cost claim review prioritisation.

All data is synthetic. The project treats it as sensitive to demonstrate privacy-aware public-sector reporting practice.

## Architecture

```text
Synthetic Excel extracts
        |
        v
SharePoint-style landing folders
        |
        v
SQL Server raw and staging tables
        |
        v
SQL key maps and controlled mapping tables
        |
        v
Conformed integration tables
        |
        v
Reconciliation outputs and curated marts/views
        |
        +--> Excel financial and performance pack
        +--> Power BI Dataflow Gen1 and Power BI report
        +--> FOI-style controlled extract
        +--> Optional ML high-cost claim appendix
```

Power BI uses curated SQL views from the `WorkersCompReporting` database through an on-premises gateway:

```text
Local SQL Server
        |
        v
WorkersCompReporting curated views
        |
        v
On-premises data gateway 
        |
        v
Power BI Dataflow Gen1
        |
        v
Power BI Desktop report
```

## Final Deliverables

| Deliverable | Location |
| --- | --- |
| Excel financial and performance pack | `reports/excel_workpapers/Workers_Compensation_Financial_Performance_Pack_2025-06.xlsx` |
| Annual-report-style pack notes | `reports/annual_report_style_financial_pack.md` |
| Power BI report | `powerbi/WorkersCompReportDashboard.pbix` |
| Power BI screenshots | `powerbi/screenshots/` |
| FOI-style controlled extract documentation | `docs/foi_style_controlled_extract.md` |
| High-cost claim ML appendix documentation | `docs/high_cost_claim_ml_extension.md` |
| ML evidence outputs | `data/analysis_outputs/high_cost_claim_model/` |
| Executive briefing | `docs/executive_briefing.md` |

## Repository Map

| Path | Purpose |
| --- | --- |
| `data/` | Synthetic raw extracts, reconciliation outputs, analysis outputs, and ML evidence files. |
| `docs/` | Methodology, governance, mapping, privacy, Power BI, FOI, ML, and briefing documentation. |
| `powerbi/` | Power BI report file and screenshots. |
| `reports/` | Excel financial pack and report notes. |
| `scripts/` | Python scripts for synthetic data generation and optional ML workflow. |
| `sql/` | SQL Server scripts for raw, staging, mapping, integration, quality, reconciliation, marts, reporting queries, and ML view creation. |

## Key Documentation

| Document | What it explains |
| --- | --- |
| `docs/transformation_logic.md` | End-to-end data transformation design and curated view catalogue. |
| `docs/financial_statement_mapping.md` | Financial statement lines, claims expense note, liability note, and reconciliation mapping. |
| `docs/performance_indicator_methodology.md` | Statement-of-performance indicator formulas, targets, units, and caveats. |
| `docs/reporting_obligations_register.md` | Reporting obligation groups, status logic, approval controls, and review flags. |
| `docs/powerbi_report_guide.md` | Power BI pages, metrics, validation approach, and delivery notes. |
| `docs/how_to_use_reporting_outputs.md` | One-page user guide for Excel and Power BI report consumers. |
| `docs/foi_style_controlled_extract.md` | FOI-style request context, suppression rules, and disclosure caveats. |
| `docs/high_cost_claim_ml_extension.md` | Optional ML model design, metrics, interpretation, and governance caveats. |
| `docs/public_sector_context.md` | Public-sector WHS, workers compensation, privacy, FOI, and financial governance framing. |
| `docs/executive_briefing.md` | Short stakeholder-ready project summary and interview narrative. |

## Reporting Outputs

The final reporting layer is built from curated SQL views, not raw source tables.

| Area | Example curated views |
| --- | --- |
| Claims operations | `dbo.vw_claims_operational_summary`, `dbo.vw_return_to_work_summary` |
| Claims finance | `dbo.vw_claims_financial_summary`, `dbo.vw_claims_expense_note` |
| Financial reporting | `dbo.vw_financial_income_expenses`, `dbo.vw_financial_assets_liabilities`, `dbo.vw_financial_cash_flows`, `dbo.vw_financial_budget_variance` |
| Performance | `dbo.vw_statement_of_performance` |
| Governance | `dbo.vw_load_audit_summary`, `dbo.vw_data_quality_summary`, `dbo.vw_source_reconciliation_summary`, `dbo.vw_reporting_obligation_status` |
| FOI/privacy | `dbo.vw_foi_extract_deidentified` |
| ML appendix | `dbo.vw_high_cost_claim_model_dataset` |

## Portfolio Highlights

- 2,000 synthetic claims loaded and validated.
- 1,290 lost-time claims and 279 serious incident claims surfaced in reporting.
- Total claim cost validates at approximately `$25.49m`.
- Outstanding claims liability validates at approximately `$55.99m`.
- Power BI report includes Executive Overview, Claims Operations, Financial Performance, Governance & Controls, and ML Appendix pages.
- FOI-style extract applies small-count suppression and excludes direct identifier columns.
- ML appendix uses risk scores for ranked review prioritisation only, with clear governance caveats.

## How To Review The Project

1. Start with `docs/executive_briefing.md` for the short business story.
2. Review `docs/transformation_logic.md` for the technical flow and curated view catalogue.
3. Use `docs/how_to_use_reporting_outputs.md` to navigate the Excel and Power BI outputs.
4. Open the Excel pack in `reports/excel_workpapers/`.
5. Review Power BI screenshots in `powerbi/screenshots/`.
6. Read `docs/foi_style_controlled_extract.md` for privacy and disclosure controls.
7. Read `docs/high_cost_claim_ml_extension.md` for the optional ML appendix.

## Caveats

- This is a synthetic portfolio project, not a production system.
- Financial mappings support annual-report-style presentation only and are not official statutory mappings.
- Actuarial outputs are support and reconciliation outputs only, not certified actuarial valuations.
- Power BI is positioned as interactive management reporting, not formal financial statement production.
- FOI-style outputs demonstrate technical de-identification and suppression, not legal release approval.
- ML outputs are exploratory and support triage prioritisation only; they are not used for entitlement, liability, claim acceptance, worker performance, actuarial valuation, or FOI release decisions.
