# Power BI Report Guide

## Purpose

The Power BI report is an interactive management reporting output for the Workers Compensation Reporting portfolio project. It brings together operational claims, return-to-work, financial, performance, reconciliation, data quality, and reporting obligation summaries from curated SQL views.

The report is designed for executive scanning and portfolio discussion. It is not a formal financial statement production tool, a certified actuarial model, or a claim-level case management system.

For a short user-facing guide to both the Excel workbook and Power BI report,
see `docs/how_to_use_reporting_outputs.md`.

## Implemented Architecture

```text
SQL Server / SSMS on EIGEN
        |
WorkersCompReporting curated SQL views
        |
On-premises data gateway: EIGEN-SQL-Gateway
        |
Power BI Dataflow Gen1
        |
Power BI Desktop import model
        |
Published Power BI report
```

Power BI imports Dataflow Gen1 entities that are sourced from curated SQL views. The report does not connect directly to raw SharePoint extracts, raw SQL tables, or direct worker-identifying source data.

## Dataflows

The Power BI workspace uses Dataflow Gen1 because Dataflow Gen2 is not enabled in the current workspace.

| Dataflow | Purpose |
| --- | --- |
| `df_claims_operations` | Claims operations, return-to-work, and claims trend insight views. |
| `df_claims_financial` | Claims financial summary and claims expense note views. |
| `df_performance_governance` | Statement of performance, data quality, reconciliation, load audit, and reporting obligation views. |
| `df_financial_reporting` | Financial statement, budget variance, cash flow, liability note, and actuarial-support reconciliation views. |

## Imported Report Tables

The imported entities were renamed in Power BI Desktop to business-friendly names:

| Area | Imported tables |
| --- | --- |
| Claims operations | `Claims Operational Summary`, `Return To Work Summary`, `Claims Trend Liability Insight` |
| Claims finance | `Claims Financial Summary`, `Claims Expense Note` |
| Financial reporting | `Financial Income Expenses`, `Financial Assets Liabilities`, `Financial Cash Flows`, `Financial Budget Variance`, `Outstanding Claims Liability Note`, `Actuarial Valuation Reconciliation` |
| Governance and performance | `Statement Of Performance`, `Load Audit Summary`, `Data Quality Summary`, `Source Reconciliation Summary`, `Reporting Obligation Status` |

Lightweight calculated dimension tables are documented in `docs/powerbi_semantic_model_design.md` and scripted in `powerbi/semantic_model_dimension_tables.dax`. They are used only where they help shared filtering without creating misleading relationships across differently grained summary views.

## Report Pages

### 1. Executive Overview

Purpose: provide a one-page leadership summary of claim volume, lost-time pressure, total claim cost, overdue reporting obligations, and return-to-work performance.

Key cards:

| KPI | Validated value |
| --- | ---: |
| Total Claims | 2,000 |
| Lost Time Claims | 1,290 |
| Total Claim Cost | 25.49M |
| Overdue Obligations | 3 |
| Return To Work Rate | 20.86% |

Main visuals:

| Visual | What it shows |
| --- | --- |
| Claims by Agency | Relative operational claim volume by agency. |
| Claim Cost by Agency | Financial concentration of claim costs by agency. |
| Lost-Time Claims and RTW Rate by Agency | Combines operational pressure with return-to-work outcomes. |
| Reporting Obligations by Status | Governance workload and overdue status distribution. |

Screenshot: `powerbi/screenshots/1_executive_overview.png`

### 2. Claims Operations

Purpose: show operational claims pressure, serious incidents, injury profile, lost-time distribution, and claim status mix.

Key cards:

| KPI | Validated value |
| --- | ---: |
| Total Claims | 2,000 |
| Active Claims | 796 |
| Closed Claims | 561 |
| Serious Incident Claims | 279 |
| Average Days Lost | 28.98 |

Main visuals:

| Visual | What it shows |
| --- | --- |
| Serious Incident Claims by Agency | Agencies with the highest serious incident claim counts. |
| Claims by Injury Type | Injury mix, including sprain or strain and psychological injury volumes. |
| Lost-Time Claims by Agency | Lost-time pressure by agency. |
| Claims by Claim Status | Distribution of active, closed, open, rejected, lodged, and pending liability decision claims. |

Screenshot: `powerbi/screenshots/2_claims_operations.png`

### 3. Financial Performance

Purpose: show claims cost, payment, recovery, high-cost claim, budget variance, and claims expense note drivers.

Key cards:

| KPI | Validated value |
| --- | ---: |
| Total Claim Cost | 25.49M |
| Gross Payment Amount | 25.73M |
| Recovery Amount | 238.45K |
| High Cost Claims | 200 |
| Major Budget Variance | 21.97M |

Main visuals:

| Visual | What it shows |
| --- | --- |
| High-Cost Claims by Agency | Concentration of high-cost claims by agency. |
| Claim Cost by Claim Type | Cost concentration across lost-time, medical-only, common law, and other claim types. |
| Detail Budget Variance | Statement-line actual, budget, variance amount, and variance percentage. |
| Claim Expense Note by Category | Claims expense note cost composition by payment category. |

The budget variance section highlights the major claims expense variance. Negative variances are retained as negative numbers and should be explained as actuals below budget, recoveries below budget, or expense lines below budget depending on the statement line.

Screenshot: `powerbi/screenshots/3_financial_performance.png`

### 4. Governance & Controls

Purpose: show whether the reporting pipeline loaded cleanly, whether unexpected data quality issues exist, and where reconciliation or reporting obligation follow-up is required.

Key cards:

| KPI | Validated value |
| --- | ---: |
| Loaded Source Rows | 52,553 |
| Rejected Source Rows | 0 |
| Unexpected DQ Review Records | 0 |
| Reconciliation Review Categories | 1 |
| Obligation Review Groups | 5 |

Main visuals:

| Visual | What it shows |
| --- | --- |
| Data Quality Checks by Category | Number of checks by data quality category. |
| Data Quality Review Detail | Expected review records and unexpected review records by category. |
| Source Reconciliation Checks by Category | Reconciliation check counts and review check counts. |
| Reporting Obligations by Status | Status mix by obligation group. |

Screenshot: `powerbi/screenshots/4_governance_controls.png`

## Core DAX Measures

The report uses simple additive or ratio measures because the SQL views already apply the main business logic.

```DAX
Total Claims =
SUM ( 'Claims Operational Summary'[claim_count] )

Lost Time Claims =
SUM ( 'Claims Operational Summary'[lost_time_claim_count] )

Serious Incident Claims =
SUM ( 'Claims Operational Summary'[serious_incident_claim_count] )

Average Days Lost =
DIVIDE (
    SUM ( 'Claims Operational Summary'[total_days_lost] ),
    SUM ( 'Claims Operational Summary'[lost_time_claim_count] )
)

Return To Work Rate =
DIVIDE (
    SUM ( 'Return To Work Summary'[return_to_work_achieved_count] ),
    SUM ( 'Return To Work Summary'[return_to_work_plan_required_count] )
)

Total Claim Cost =
SUM ( 'Claims Financial Summary'[claim_cost_amount] )

Major Budget Variance =
CALCULATE (
    SUM ( 'Financial Budget Variance'[variance_amount] ),
    'Financial Budget Variance'[statement_line] = "Claims Expense"
)
```

## Validation Evidence

Power BI totals were validated against `sql/08_reporting_queries/02_powerbi_validation_queries.sql`.

| Validation area | SQL result | Power BI result | Status |
| --- | ---: | ---: | --- |
| Total claims | 2,000 | 2,000 | Pass |
| Lost-time claims | 1,290 | 1,290 | Pass |
| Serious incident claims | 279 | 279 | Pass |
| Return-to-work rate | 20.86% | 20.86% | Pass |
| Claim cost amount | 25.49M | 25.49M | Pass |
| High-cost claims | 200 | 200 | Pass |
| Overdue obligations | 3 | 3 | Pass |
| Loaded source rows | 52,553 | 52,553 | Pass |
| Rejected source rows | 0 | 0 | Pass |
| Unexpected DQ review records | 0 | 0 | Pass |
| Reconciliation review categories | 1 | 1 | Pass |
| Obligation review groups | 5 | 5 | Pass |

The SQL validation also confirms:

- statement of performance indicator count: 7;
- below-target performance indicators: 2;
- data quality check count: 67;
- total expected review records: 81,645;
- unexpected review records: 0;
- reporting obligation count: 73;
- source reconciliation categories: 4;
- source reconciliation checks: 21;
- source reconciliation review checks: 2.

## Privacy And Release Controls

The report is built from aggregated curated views. Direct worker identifiers are not shown on report pages.

Privacy controls applied:

- Power BI imports from curated SQL views through Dataflow Gen1.
- Raw SharePoint extracts are not used as direct report sources.
- Worker names and direct employee identifiers are excluded from visible report pages.
- FOI-style de-identification and small-count suppression are handled separately through the controlled FOI extract.
- Psychological injury, serious incident, and review-control information is presented only at aggregate reporting levels.

## Caveats

The report should be interpreted with these caveats:

- It is an interactive management reporting product, not the system of record.
- Financial visuals support management discussion and reconciliation follow-up, not formal financial statement production.
- Outstanding claims liability and actuarial valuation reconciliation outputs are actuarial-support extracts only and are not certified actuarial valuations.
- Claims trend and liability insight outputs are exploratory management insights and are not prediction models.
- Review flags indicate known records or grouped outputs requiring follow-up; they do not necessarily indicate data failure.
- Budget variance outputs require business commentary before stakeholder publication.

## Delivery Status

| Item | Status |
| --- | --- |
| Dataflow Gen1 source layer created | Complete |
| On-premises gateway configured | Complete |
| Power BI Desktop import model created | Complete |
| Lightweight dimensions created | Complete |
| Four report pages created | Complete |
| Power BI totals validated against SQL | Complete |
| No direct worker identifiers visible | Complete |
| Screenshots saved to `powerbi/screenshots/` | Complete |
| Screenshots uploaded to SharePoint `04_Reporting_Outputs/` | Complete |
| Report published to `Workers Compensation Reporting Portfolio` workspace | Complete |
