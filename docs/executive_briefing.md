# Executive Briefing

## Portfolio Summary

This project demonstrates an end-to-end workers' compensation reporting portfolio built from synthetic source extracts.

The solution covers:

- source ingestion and load audit;
- SQL raw, staging, mapping, integration, reconciliation, mart, and curated view layers;
- annual-report-style Excel financial and performance pack;
- Power BI management dashboard;
- FOI-style de-identified extract with small-count suppression;
- optional high-cost claim ML appendix for ranked review prioritisation.

The key design choice is separation of concerns: raw data is preserved, mappings are controlled, business entities are conformed, reporting views are curated, and final outputs consume the curated layer.

## Architecture

```text
Synthetic Excel extracts
        |
        v
SharePoint-style source folders
        |
        v
SQL raw and staging tables
        |
        v
SQL key maps and controlled classification maps
        |
        v
Conformed int tables
        |
        v
Reconciliation outputs and curated marts/views
        |
        v
Excel pack, Power BI Dataflows, FOI extract, and ML appendix
```

Power BI uses:

```text
Local SQL Server EIGEN
        |
        v
WorkersCompReporting curated SQL views
        |
        v
On-premises data gateway EIGEN-SQL-Gateway
        |
        v
Power BI Dataflow Gen1
        |
        v
Power BI Desktop report
```

## Final Outputs

| Output | Location or evidence | Status |
| --- | --- | --- |
| Excel annual-report-style financial and performance pack | `reports/excel_workpapers/Workers_Compensation_Financial_Performance_Pack_2025-06.xlsx` | Complete |
| Power BI report | Published to `Workers Compensation Reporting Portfolio` workspace | Complete |
| Power BI screenshots | `powerbi/screenshots/` and SharePoint `04_Reporting_Outputs/` | Complete |
| FOI-style validation summary | `FOI_Style_Validation_Summary_2025-06.csv` uploaded to SharePoint `04_Reporting_Outputs/` | Complete |
| ML high-cost risk evidence outputs | `data/analysis_outputs/high_cost_claim_model/` | Complete |
| Project documentation | `docs/` | Complete for final wrap-up |

## Business Findings From The Synthetic Portfolio

| Area | Finding |
| --- | --- |
| Claims operations | 2,000 claims, 1,290 lost-time claims, 279 serious incident claims, and 37,390 total days lost were validated for the reporting period. |
| Return to work | 1,213 claims required RTW plans and 253 achieved RTW, giving a 20.86% RTW rate. |
| Claims finance | Total claim cost validates at `$25.491m`; 200 claims are classified as high-cost by the curated P90 threshold. |
| Financial reporting | Outstanding Claims Liability is `$55.990m`; Claims Expense is the major budget variance at `$21.974m` above budget. |
| Performance | Seven indicators are reported; two conformance ratings are below target and five indicators are reported without target classification. |
| Governance | 73 reporting obligations are tracked, including 3 overdue obligations and 5 review-required groups. |
| Data quality | Source row counts reconcile to loaded rows; unexpected DQ review records validate at zero. |
| Privacy | FOI-style extract has 504 grouped rows, 366 suppressed groups, and zero suppressed-value exposure. |
| ML appendix | XGBoost is the metric-leading model, with ROC AUC 0.8544, average precision 0.4783, and top-rank capture rate 45%. |

## Role Alignment Matrix

| Role requirement | Project evidence |
| --- | --- |
| Data analysis and reporting | Curated SQL views, Excel pack, Power BI report, and interview demo queries. |
| Financial reporting support | Financial statement mapping, budget variance, claims expense note, liability note, and reconciliation outputs. |
| Data quality and governance | Load audit, data quality checks, source reconciliation summaries, reporting obligations register, and review flags. |
| Stakeholder communication | Executive briefing, report guide, Excel commentary, Power BI screenshots, and caveats. |
| Privacy awareness | FOI-style extract, small-count suppression, direct identifier exclusion, and disclosure caveats. |
| Technical delivery | Modular SQL scripts, Power BI Dataflows, on-premises gateway connection, Python ML extension, and documented outputs. |

## Stakeholder Questions And Answers

| Stakeholder question | Where the project answers it |
| --- | --- |
| What happened this reporting period? | Executive Overview, Claims Operations, and statement-of-performance outputs. |
| Where are the largest costs? | Financial Performance page, claims financial summary, claims expense note, and high-cost claim analysis. |
| Which controls need attention? | Governance & Controls page, data quality summary, source reconciliation summary, and reporting obligations register. |
| Can the financial numbers be traced? | Financial statement mapping, reconciliation summary, and Excel pack source tabs. |
| Is the FOI extract privacy safe? | FOI-style controlled extract documentation and validation summary. |
| Can we prioritise high-cost claim review? | Optional ML appendix using ranked risk scores and governance caveats. |

## Assumptions And Limitations

- All data is synthetic and designed for portfolio demonstration.
- Financial statement mappings are annual-report-style mappings, not official statutory mappings.
- Actuarial outputs are actuarial-support reconciliations only and are not certified actuarial valuations.
- Power BI is an interactive management reporting layer, not the formal financial statement production tool.
- FOI-style outputs demonstrate technical de-identification and suppression, not a legal release decision.
- ML outputs are exploratory and support triage prioritisation only.
- The optional ML appendix uses a production-conservative feature set and excludes cost fields to avoid leakage.

## Interview Narrative

The project can be explained in four steps:

1. I built the reporting foundation first: raw, staging, mapping, integration, reconciliation, curated views, and final outputs are separated.
2. I used controlled mappings and reconciliations so financial and operational outputs can be traced and validated.
3. I treated governance, data quality, reporting obligations, and privacy as first-class outputs, not side checks.
4. I added an optional ML appendix only after the core reporting was complete, and clearly framed it as triage support rather than decision automation.

## Close-Out Statement

The portfolio is ready to present as a complete reporting demonstration. It shows SQL data engineering, financial reporting support, Power BI delivery, governance controls, privacy-aware disclosure, and a carefully caveated ML extension.
