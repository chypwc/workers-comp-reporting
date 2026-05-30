# Transformation Logic

## Purpose

This document explains how raw synthetic workers' compensation source extracts are transformed into controlled reporting data.

The project uses a production-style pattern:

```text
SharePoint raw Excel extracts
        |
        v
SQL raw tables
        |
        v
SQL staging tables
        |
        v
SQL key maps and controlled classification maps
        |
        v
Conformed intermediate tables
        |
        v
Curated marts and reporting views
        +--> Excel financial pack
        +--> FOI-style extract
        +--> Power BI Dataflow Gen1 through on-premises gateway
                |
                v
             Power BI Desktop semantic model and report
```

The transformation logic is designed to demonstrate data custody, data quality, privacy-aware reporting, financial reporting support, and repeatable SQL-based reporting.

## Transformation Principles

- Raw source values are preserved in the `raw` schema.
- Typed and standardised source values are stored in the `stg` schema.
- SQL-generated keys are created in the `map` schema and used from staging onward where practical.
- Controlled classification mappings are stored in the `map` schema instead of being hard-coded repeatedly in reporting queries.
- Conformed business entities are created in the `int` schema.
- Final reporting tables and views are created in the `mart` schema or exposed as `vw_*` views.
- Excel and FOI-style outputs should use curated SQL outputs, not raw source tables directly.
- Power BI should import Dataflow Gen1 entities sourced from curated SQL views through the on-premises gateway, not raw source tables.

## Entity Key Mapping

Entity key maps create SQL-controlled surrogate keys from source identifiers.

Examples:

| Source entity | Key map | Generated key |
| --- | --- | --- |
| Worker | `map.worker_key_map` | `worker_key` |
| Incident | `map.incident_key_map` | `incident_key` |
| Claim | `map.claim_key_map` | `claim_key` |
| Claim payment | `map.payment_key_map` | `payment_key` |
| Ledger row | `map.ledger_key_map` | `ledger_key` |
| Budget row | `map.budget_key_map` | `budget_key` |
| Valuation row | `map.valuation_key_map` | `valuation_key` |
| Investment income row | `map.investment_income_key_map` | `investment_income_key` |
| Reporting request | `map.reporting_request_key_map` | `reporting_request_key` |
| Reporting obligation | `map.reporting_obligation_key_map` | `reporting_obligation_key` |
| Conformance assessment | `map.conformance_assessment_key_map` | `conformance_assessment_key` |

Raw business-facing numbers and source-system IDs are retained for lineage and audit, but reporting outputs should use generated keys or aggregated values.

## Controlled Mapping Tables

Controlled mapping tables translate source codes and raw values into reporting-ready classifications.

These tables improve:

- repeatability;
- auditability;
- transparency;
- report consistency;
- Power BI filtering;
- Excel financial statement preparation;
- FOI-style disclosure controls.

## Financial Statement Line Mapping

Table:

```text
map.financial_statement_line_map
```

Purpose:

Maps finance account and source codes to annual-report-style financial statement lines.

Examples:

| Source account | Reporting statement | Section | Line |
| --- | --- | --- | --- |
| `110300` Net GST Receivable | Assets and Liabilities | Current Receivables | Net GST Receivable |
| `420200` Claims Related Recoveries | Income and Expenses | Income | Claims Related Recoveries |
| `430100` Bank Interest Income | Income and Expenses | Income | Investment Income |
| `430200` Investment Interest Income | Income and Expenses | Income | Investment Income |
| `430300` Distribution Income | Income and Expenses | Income | Investment Income |
| `500100` Claims Expense | Income and Expenses | Expenses | Claims Expense |
| `599999` Legacy suspense claims account | Income and Expenses | Unmapped or Review | Legacy Suspense Claims Account |

The legacy suspense account is intentionally mapped to a review line. It should not be silently included in formal reporting without review.

Investment income uses `source_domain = 'investment_income_account'` and maps source investment account codes into the same financial statement line structure as ledger and budget accounts.

## Payment Category Mapping

Table:

```text
map.payment_category_map
```

Purpose:

Maps raw claim payment categories into controlled payment reporting categories.

Examples:

| Raw category | Reporting category | Group | Review required |
| --- | --- | --- | --- |
| Weekly Compensation | Weekly Compensation | Income Replacement | No |
| Medical | Medical and Treatment | Treatment and Care | No |
| Rehabilitation | Rehabilitation | Return to Work Support | No |
| Common Law Settlement | Common Law Settlement | Legal and Settlement | No |
| Treatment - legacy code | Medical and Treatment | Treatment and Care | Yes |

The legacy treatment code is included in claim cost but flagged for review.

## Operational Classification Mapping

Table:

```text
map.operational_classification_map
```

Purpose:

Standardises claim status, claim type, liability status, injury type, and psychological or physical injury flags.

Examples:

| Domain | Source value | Reporting value | Group | Review required |
| --- | --- | --- | --- | --- |
| `claim_status` | Pending Liability Decision | Pending Liability Decision | Open or Pending | No |
| `claim_type` | Lost Time | Lost Time | Lost Time | No |
| `injury_type` | Psychological injury | Psychological Injury | Psychological Injury | No |
| `injury_type` | Other/Unclear | Other or Unclear | Review or Other | Yes |
| `injury_type` | Legacy injury code | Other or Unclear | Review or Other | Yes |
| `injury_type` | Musculoskeletal strain - legacy | Sprain or Strain | Physical Injury | Yes |
| `incident_status` | Under Review | Under Review | Under Review | No |

Unclear and legacy injury values are kept but flagged for review.

## Reporting And Privacy Classification Mapping

Table:

```text
map.reporting_privacy_classification_map
```

Purpose:

Defines privacy and disclosure controls for reporting request types, personal information flags, disclosure review flags, and sensitive field categories.

Examples:

| Domain | Source value | Reporting group | Disclosure review | External release |
| --- | --- | --- | --- | --- |
| `request_type` | FOI-style | External Disclosure | Required | Not automatically allowed |
| `request_type` | Regulatory | Formal Reporting | Required | Allowed subject to controls |
| `personal_information_requested_flag` | 1 | Privacy Review Required | Required | Not automatically allowed |
| `sensitive_field_category` | employee_number | Direct Identifier | Required | Not allowed |
| `sensitive_field_category` | psychological_injury | Sensitive Health Information | Required | Not automatically allowed |

Small-count suppression is set at a threshold of 5 for FOI-style and sensitive health groupings. This means grouped counts from 1 to 4 should be suppressed in controlled external outputs.

## Performance Indicator Method Mapping

Table:

```text
map.performance_indicator_method_map
```

Purpose:

Defines the calculation method and interpretation for performance indicators used in Excel and Power BI.

Examples:

| Indicator | Calculation | Target direction |
| --- | --- | --- |
| Serious injury incidence rate | Serious incidents divided by FTE, multiplied by 1,000 | Lower is better |
| Return-to-work rate | Cases with actual return-to-work date divided by cases requiring return-to-work tracking | Higher is better |
| Average days lost | Total initial days lost divided by lost-time claim count | Lower is better |
| Asset-to-liability ratio | Available financial assets divided by outstanding claims liability | Higher is better |
| Reporting obligations completed by due date | On-time submitted obligations divided by obligations due | Higher is better |

These mappings document methodology before dashboards or financial packs are built.

## How Mappings Are Used

The controlled mappings are used in the conformed `int` layer and will continue to be used in later reporting stages:

| Stage | Use of mappings |
| --- | --- |
| `int` integration tables | Standardise source values and attach reporting classifications |
| Reconciliation scripts | Group ledger, payment, valuation, and budget values consistently |
| Curated marts/views | Produce reporting-ready tables for Excel, Power BI, and FOI outputs |
| Excel financial pack | Generate annual-report-style financial statement rows |
| Power BI report | Provide consistent slicers, groups, measures, and status categories |
| FOI-style extract | Remove or suppress sensitive and small-count data |

## Power BI Dataflow Consumption

The implemented Power BI path is:

```text
Local SQL Server: EIGEN
        |
        v
WorkersCompReporting curated SQL views
        |
        v
On-premises data gateway: EIGEN-SQL-Gateway
        |
        v
Power BI Dataflow Gen1
        |
        v
Power BI Desktop semantic model and report
```

Dataflow Gen1 is used because Dataflow Gen2 is not enabled in the current workspace. The gateway connection uses a read-only SQL login and keeps Power BI away from raw Excel extracts and raw SQL tables.

| Dataflow | Purpose |
| --- | --- |
| `df_claims_operations` | Operational claims and return-to-work entities |
| `df_claims_financial` | Claims cost, expense note, and trend/liability insight entities |
| `df_performance_governance` | Performance, reconciliation, data quality, reporting obligation, and load audit entities |
| `df_financial_reporting` | Financial statement, budget variance, liability note, and valuation reconciliation entities |

## Conformed Integration Layer Status

The Day 2 conformed integration layer has been implemented in:

| Script | Implemented tables |
| --- | --- |
| `sql/04_integration/01_create_int_claims_tables.sql` | `int.claims`, `int.incidents`, `int.claim_status_history`, `int.injury_management_cases`, `int.claim_payments` |
| `sql/04_integration/02_create_int_finance_tables.sql` | `int.general_ledger_mapped`, `int.budget_mapped`, `int.investment_income_mapped`, `int.claim_liability_valuation` |
| `sql/04_integration/03_create_int_governance_tables.sql` | `int.reporting_requests`, `int.reporting_obligations`, `int.conformance_assessments` |
| `sql/04_integration/04_create_int_performance_tables.sql` | `int.hr_fte_reference` |

The integration layer uses generated SQL keys from `map.*_key_map` tables, uses controlled mappings where mapping tables exist, and avoids carrying direct worker identifiers into reporting-ready tables. `int.investment_income_mapped` now carries financial statement metadata from `map.financial_statement_line_map`, so investment income reaches curated financial views through the same controlled mapping pattern as ledger and budget lines.

Two minor design notes are intentional for this stage:

- `int.injury_management_cases` currently passes through case status and case type values because no separate case classification mapping table has been created.
- `int.reporting_obligations` currently groups obligation types using SQL `CASE` logic. This is acceptable for the current portfolio stage, but a future `map.obligation_type_map` would make this more consistent with the other controlled mappings.

## Curated Reporting View Catalogue

The Day 4 curated layer exposes reusable views for Excel reporting, Power BI Dataflows and modelling, FOI-style disclosure, validation, and interview demonstration queries. Final outputs should use these curated views or marts instead of reading raw source tables directly.

| Curated output | Source script | Primary purpose | Intended use |
| --- | --- | --- | --- |
| `mart.claims_operational` | `sql/07_marts/01_claims_operational_marts.sql` | Conformed operational claims mart with claim, incident, lost-time, serious incident, and review-control fields. | Power BI model, validation, interview demo |
| `dbo.vw_claims_operational_summary` | `sql/07_marts/01_claims_operational_marts.sql` | Aggregated claims activity by agency, claim type, status, liability, and injury group. | Power BI visuals and KPI validation |
| `dbo.vw_return_to_work_summary` | `sql/07_marts/01_claims_operational_marts.sql` | Return-to-work and injury management summary using one consistent RTW denominator and rate calculation. | Power BI RTW page and validation |
| `mart.claims_financial` | `sql/07_marts/02_claims_financial_marts.sql` | Claims financial mart with payments, recoveries, GST, net cost, high-cost flags, and payment-control indicators. | Power BI model, Excel support, validation |
| `dbo.vw_claims_financial_summary` | `sql/07_marts/02_claims_financial_marts.sql` | Aggregated claim cost, payment, recovery, high-cost, and payment review measures. | Power BI finance visuals and validation |
| `dbo.vw_claims_expense_note` | `sql/07_marts/02_claims_financial_marts.sql` | Annual-report-style claims expense note lines and review flags. | Excel financial pack |
| `dbo.vw_claims_trend_liability_insight` | `sql/07_marts/02_claims_financial_marts.sql` | Exploratory trend and liability support insight across claims, payments, and high-cost groups. | Interview discussion and optional dashboard appendix |
| `dbo.vw_financial_income_expenses` | `sql/07_marts/03_financial_statement_views.sql` | Income and expense statement lines from mapped ledger and investment income records. | Excel financial pack |
| `dbo.vw_financial_assets_liabilities` | `sql/07_marts/03_financial_statement_views.sql` | Assets and liabilities statement lines, including net GST receivable and outstanding claims liability. | Excel financial pack |
| `dbo.vw_financial_cash_flows` | `sql/07_marts/03_financial_statement_views.sql` | Cash inflow, cash outflow, and other cash movement lines derived from mapped financial activity. | Excel financial pack |
| `dbo.vw_financial_budget_variance` | `sql/07_marts/03_financial_statement_views.sql` | Budget-to-actual statement-line comparison with variance and review flags. | Excel financial pack and reconciliation discussion |
| `dbo.vw_outstanding_claims_liability_note` | `sql/07_marts/03_financial_statement_views.sql` | Outstanding claims liability note output from valuation records. | Excel financial pack |
| `dbo.vw_actuarial_valuation_reconciliation` | `sql/07_marts/03_financial_statement_views.sql` | Latest valuation reconciliation results by reporting period and category. | Excel support and control validation |
| `dbo.vw_statement_of_performance` | `sql/07_marts/04_performance_views.sql` | Performance indicators using documented methodology, targets, denominator checks, and status labels. | Excel performance pack and Power BI performance page |
| `dbo.vw_load_audit_summary` | `sql/07_marts/05_data_quality_and_obligations_views.sql` | Source file load completeness, rejection, and review summary. | Data quality evidence and interview demo |
| `dbo.vw_data_quality_summary` | `sql/07_marts/05_data_quality_and_obligations_views.sql` | Data quality checks split between expected and unexpected review records. | Governance dashboard and validation |
| `dbo.vw_source_reconciliation_summary` | `sql/07_marts/05_data_quality_and_obligations_views.sql` | Latest source reconciliation runs, pass/review counts, and variance amounts. | Governance dashboard, Excel validation, interview demo |
| `dbo.vw_reporting_obligation_status` | `sql/07_marts/05_data_quality_and_obligations_views.sql` | Reporting obligation status, timeliness, approval controls, and review flags. | Power BI governance page and validation |
| `dbo.vw_foi_extract_deidentified` | `sql/07_marts/06_foi_extract_view.sql` | Aggregated de-identified FOI-style extract with direct identifiers excluded and small-count suppression applied. | FOI-style controlled extract |

## Reporting Query Layer

The reporting query scripts in `sql/08_reporting_queries/` demonstrate how the curated layer is consumed by different final outputs.

| Script | Purpose | Main curated dependencies |
| --- | --- | --- |
| `01_excel_financial_pack_queries.sql` | Provides worksheet-ready extracts for the Excel financial and performance pack. | Financial statement views, claims expense note, performance view, reconciliation and governance views |
| `02_powerbi_validation_queries.sql` | Provides SQL control totals to validate Power BI KPI cards and page totals. | Claims operational, RTW, financial, performance, governance, reconciliation, and FOI views |
| `03_foi_sample_query.sql` | Provides a sample FOI-style request context, controlled de-identified extract, and release-control validation. | `dbo.vw_foi_extract_deidentified`, `int.reporting_requests` |
| `04_interview_demo_queries.sql` | Provides a high-signal walkthrough of the full project for interview discussion. | Curated financial, claims, performance, governance, reconciliation, and FOI views |

## Curated Layer Validation Status

The Day 4 curated layer has been validated using SQL query outputs:

| Area | Validation result |
| --- | --- |
| Claims operations | 2,000 claims, 1,290 lost-time claims, 279 serious incident claims, and review-control counts surfaced. |
| Return to work | 1,213 claims required RTW plans, 253 achieved RTW, and the RTW rate validates at 0.2086. |
| Claims financial | Gross payments, recoveries, GST, net cost, high-cost claims, duplicate payments, and review counts validate to the curated summaries. |
| Financial reporting | Income/expense, assets/liabilities, cash flows, budget variance, claims expense note, liability note, and valuation reconciliation views compile and support Excel extracts. |
| Statement of performance | Seven indicators validate, with two below target and no denominator review issues. |
| Data quality | Latest checks separate expected review records from unexpected review records, with zero unexpected review records in the validated output. |
| Reporting obligations | Seventy-three obligations validate, including overdue, approval-control, and classification-review group counts. |
| Source reconciliation | Four reconciliation categories validate, with budget-to-actual identified as the only review category. |
| FOI/privacy | 504 grouped FOI rows validate, 366 suppressed groups have zero exposure, and no direct identifier columns are exposed. |

## Important Caveats

- Mapping tables are synthetic and designed for portfolio demonstration.
- Mapping values are based on the synthetic source extracts, not real ACT Government production classifications.
- Review-required rows should be explained in reporting caveats.
- Financial statement mappings support annual-report-style reporting but are not official statutory mappings.
- Actuarial-support mappings support reconciliation and learning only. They are not certified actuarial valuation methods.
- Privacy mappings support controlled extract logic, but real disclosure decisions would require authorised review.

## Final Output Traceability

The completed portfolio uses the curated SQL layer as the controlled source for final reporting outputs.

| Final output | Controlled source |
| --- | --- |
| Excel financial and performance pack | Financial, claims note, performance, reconciliation, data quality, and obligation views from `dbo.vw_*`. |
| Power BI report | Dataflow Gen1 entities sourced from curated SQL views through the on-premises gateway. |
| FOI-style validation output | `dbo.vw_foi_extract_deidentified` plus governed request context from `int.reporting_requests`. |
| Optional ML appendix | `dbo.vw_high_cost_claim_model_dataset`, which is derived from curated SQL outputs and excludes direct identifiers and cost fields from input features. |

No final deliverable is intended to read directly from raw source tables.

## Documentation Close-Out

The transformation logic is supported by the following companion documents:

| Document | Purpose |
| --- | --- |
| `docs/financial_statement_mapping.md` | Explains financial statement, budget variance, claims expense note, and liability note mapping. |
| `docs/performance_indicator_methodology.md` | Documents performance indicator formulas, targets, units, and interpretation. |
| `docs/reporting_obligations_register.md` | Documents obligation status, approval controls, review flags, and governance outputs. |
| `docs/foi_style_controlled_extract.md` | Documents privacy-safe extract logic and release caveats. |
| `docs/powerbi_report_guide.md` | Documents the Power BI pages, validation approach, and delivery notes. |
| `docs/high_cost_claim_ml_extension.md` | Documents the optional high-cost claim ML appendix and governance caveats. |
| `docs/executive_briefing.md` | Summarises the completed portfolio for stakeholder or interview presentation. |
