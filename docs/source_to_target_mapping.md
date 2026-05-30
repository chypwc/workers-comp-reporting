# Source-To-Target Mapping

## Purpose

This document maps each synthetic source extract to its SharePoint landing folder, SQL raw table, SQL staging table, conformed/intermediate table, curated output, Power BI Dataflow layer, and final reporting use.

The goal is to show clear lineage from files received through the SharePoint landing process to SQL Server custody, staging, quality checks, reconciliation, and later Excel, Power BI, and FOI-style outputs.

Power BI uses an additional governed consumption layer in this implementation:

```text
SQL Server on desktop: EIGEN
        ↓
WorkersCompReporting curated SQL views
        ↓
On-premises data gateway: EIGEN-SQL-Gateway
        ↓
Power BI Dataflow Gen1
        ↓
Power BI Desktop semantic model and report
```

The SQL Server instance is hosted locally on desktop server `EIGEN` and managed through SQL Server Management Studio. Dataflows use a read-only SQL login through the gateway. Power BI Desktop imports from the Dataflows, not from raw Excel extracts.

## Mapping Principles

- Raw Excel extracts land in the controlled SharePoint document library.
- The local `data/raw_excel/` folder mirrors the SharePoint raw extract landing area.
- CSV files in `data/raw_csv/` are conversion copies used for SQL Server import.
- SQL raw tables use the actual source-shaped extract names and preserve source values.
- SQL staging tables convert raw source values into typed dates, numbers, flags, and generated keys.
- `map.*_key_map` tables create stable SQL keys for workers, incidents, claims, payments, finance records, valuation records, and reporting records.
- Conformed `int.*` tables hold implemented reporting-safe intermediate structures.
- Curated `mart.*` tables and `vw_*` objects are reporting-ready SQL structures.
- Excel and FOI-style outputs use curated SQL outputs directly.
- Power BI imports governed Dataflow Gen1 entities that are sourced from curated SQL views through the on-premises data gateway.
- Final outputs must not use raw SharePoint files or raw SQL tables directly.

## Current Implemented Layers

| Layer | Status | Examples |
| --- | --- | --- |
| SharePoint landing | Implemented | `01_Raw_Extracts/`, `02_Load_Logs/`, `03_Validated_Extracts/` |
| Local raw Excel mirror | Implemented | `data/raw_excel/claims/claims_extract_202506_20250703.xlsx` |
| Local raw CSV import files | Implemented | `data/raw_csv/claims/claims_extract_202506_20250703.csv` |
| SQL raw tables | Implemented | `raw.claims_extract`, `raw.claim_payments` |
| SQL entity key maps | Implemented | `map.claim_key_map`, `map.payment_key_map` |
| SQL staging tables | Implemented | `stg.claims_extract`, `stg.claim_payments` |
| SQL quality result tables | Implemented | `dq.data_quality_check_run`, `dq.data_quality_check_result` |
| SQL conformed tables | Implemented | `int.claims`, `int.claim_payments`, `int.general_ledger_mapped` |
| SQL marts and views | Implemented | `mart.claims_operational`, `vw_data_quality_summary`, `vw_claims_financial_summary`, `vw_statement_of_performance` |
| Power BI Dataflows | Implemented | `df_claims_operations`, `df_claims_financial`, `df_performance_governance`, `df_financial_reporting` |
| Power BI Desktop model | In progress | Dataflow entities imported; relationships, date table, DAX measures, and report pages are next |

The Power BI semantic model design and calculated dimension table script are documented in `docs/powerbi_semantic_model_design.md` and `powerbi/semantic_model_dimension_tables.dax`.

## Power BI Dataflow Mapping

Power BI uses Dataflow Gen1 because Dataflow Gen2 is disabled in the current workspace. The dataflows refresh through the on-premises gateway and read from the local `WorkersCompReporting` SQL Server database.

| Dataflow | Curated SQL views |
| --- | --- |
| `df_claims_operations` | `dbo.vw_claims_operational_summary`, `dbo.vw_return_to_work_summary` |
| `df_claims_financial` | `dbo.vw_claims_financial_summary`, `dbo.vw_claims_expense_note`, `dbo.vw_claims_trend_liability_insight` |
| `df_performance_governance` | `dbo.vw_statement_of_performance`, `dbo.vw_source_reconciliation_summary`, `dbo.vw_data_quality_summary`, `dbo.vw_reporting_obligation_status`, `dbo.vw_load_audit_summary` |
| `df_financial_reporting` | `dbo.vw_financial_income_expenses`, `dbo.vw_financial_assets_liabilities`, `dbo.vw_financial_cash_flows`, `dbo.vw_financial_budget_variance`, `dbo.vw_outstanding_claims_liability_note`, `dbo.vw_actuarial_valuation_reconciliation` |

## Source-To-Target Summary

| Source extract | SharePoint folder | SQL raw table | SQL staging table | Key map | Conformed/intermediate table | Curated output | Final use |
| --- | --- | --- | --- | --- | --- | --- | --- |
| Agencies, business units, and workplaces reference | `01_Raw_Extracts/reference_data/` | `raw.agencies_workplaces_reference` | `stg.agencies_workplaces_reference` | `map.agency_key_map`, `map.business_unit_key_map`, `map.workplace_key_map` | Used through organisation keys in `int.*` tables | `mart.claims_operational`, `mart.financial_statements` | Agency, business unit, workplace, and financial grouping |
| Worker reference | `01_Raw_Extracts/reference_data/` | `raw.worker_reference` | `stg.worker_reference` | `map.worker_key_map` | Used through `worker_key` in operational `int.*` tables | `mart.claims_operational` | Privacy-safe worker linkage and Power BI filters |
| HR/FTE reference | `01_Raw_Extracts/hr_fte/` | `raw.hr_fte_reference` | `stg.hr_fte_reference` | `map.workplace_key_map` | `int.hr_fte_reference` | `vw_statement_of_performance` | FTE denominator for performance indicators |
| Incident extract | `01_Raw_Extracts/incidents/` | `raw.incident_extract` | `stg.incident_extract` | `map.incident_key_map`, `map.worker_key_map`, `map.workplace_key_map` | `int.incidents` | `vw_claims_operational_summary` | Operational Claims Power BI page and incident trend analysis |
| Claim extract | `01_Raw_Extracts/claims/` | `raw.claims_extract` | `stg.claims_extract` | `map.claim_key_map`, `map.incident_key_map`, `map.worker_key_map` | `int.claims` | `mart.claims_operational`, `mart.claims_financial`, `vw_foi_extract_deidentified` | Claims reporting, Power BI, financial analysis, FOI-style extract |
| Claim status history | `01_Raw_Extracts/claims/` | `raw.claim_status_history` | `stg.claim_status_history` | `map.claim_status_history_key_map`, `map.claim_key_map` | `int.claim_status_history` | `vw_claim_lifecycle_summary` | Claim lifecycle analysis |
| Injury management cases | `01_Raw_Extracts/injury_management/` | `raw.injury_management_cases` | `stg.injury_management_cases` | `map.injury_management_case_key_map`, `map.claim_key_map`, `map.worker_key_map` | `int.injury_management_cases` | `vw_return_to_work_summary` | Return to Work and Performance Power BI page |
| Claim payments | `01_Raw_Extracts/payments/` | `raw.claim_payments` | `stg.claim_payments` | `map.payment_key_map`, `map.claim_key_map`, `map.worker_key_map` | `int.claim_payments` | `mart.claims_financial`, `vw_claims_expense_note` | Claims cost reporting, Excel financial pack, ledger reconciliation |
| General ledger | `01_Raw_Extracts/finance_ledger/` | `raw.general_ledger` | `stg.general_ledger` | `map.ledger_key_map`, agency and business unit maps | `int.general_ledger_mapped` | `mart.financial_statements`, `vw_financial_income_expenses` | Excel annual-report-style financial pack |
| Investment income | `01_Raw_Extracts/finance_ledger/` | `raw.investment_income` | `stg.investment_income` | `map.investment_income_key_map`, `map.financial_statement_line_map` | `int.investment_income_mapped` | `vw_financial_income_expenses`, `vw_financial_cash_flows` | Finance note and income reporting |
| Budget extract | `01_Raw_Extracts/budget/` | `raw.budget_extract` | `stg.budget_extract` | `map.budget_key_map`, agency and business unit maps | `int.budget_mapped` | `vw_financial_budget_variance` | Budget, actual, and variance reporting |
| Claim liability valuation | `01_Raw_Extracts/valuation/` | `raw.claim_liability_valuation` | `stg.claim_liability_valuation` | `map.valuation_key_map` | `int.claim_liability_valuation` | `vw_outstanding_claims_liability_note`, `vw_actuarial_valuation_reconciliation` | Actuarial-support reconciliation and financial note support |
| Conformance assessments | `01_Raw_Extracts/conformance/` | `raw.conformance_assessments` | `stg.conformance_assessments` | `map.conformance_assessment_key_map`, `map.agency_key_map` | `int.conformance_assessments` | `vw_statement_of_performance` | Performance and assurance reporting |
| Reporting requests | `01_Raw_Extracts/reporting_requests/` | `raw.reporting_requests` | `stg.reporting_requests` | `map.reporting_request_key_map` | `int.reporting_requests` | `mart.reporting_requests`, `vw_foi_extract_deidentified` | FOI-style request tracking and controlled extract evidence |
| Reporting obligations | `01_Raw_Extracts/reporting_obligations/` | `raw.reporting_obligations` | `stg.reporting_obligations` | `map.reporting_obligation_key_map` | `int.reporting_obligations` | `vw_reporting_obligation_status` | Data Quality and Reporting Obligations Power BI page |

## SQL-Generated Outputs

| SQL output | Local folder | SharePoint folder | Purpose |
| --- | --- | --- | --- |
| `load_file_audit_202506_20250703.csv` | `data/landing_log/` | `02_Load_Logs/` | Evidence that SharePoint-landed files loaded into SQL raw tables with expected row counts |
| `latest_quality_check_summary_202506_20250703.csv` | `data/validated_extracts/data_quality/` | `03_Validated_Extracts/data_quality/` | Summary of latest quality check pass/review counts |
| `latest_quality_check_detail_202506_20250703.csv` | `data/validated_extracts/data_quality/` | `03_Validated_Extracts/data_quality/` | Full latest quality check result detail |
| `latest_quality_review_findings_202506_20250703.csv` | `data/validated_extracts/data_quality/` | `03_Validated_Extracts/data_quality/` | Current review findings and recommended actions |

## Financial Statement Mapping

Finance ledger, budget, payment, investment, and valuation extracts have been conformed in the `int` layer and will be used to build annual-report-style marts and views.

| Source | Implemented mapping or conformed logic | Planned output |
| --- | --- | --- |
| `int.general_ledger_mapped` | Financial statement line mapping | `vw_financial_income_expenses`, `vw_financial_assets_liabilities`, `vw_financial_cash_flows` |
| `int.budget_mapped` | Financial statement line mapping | `vw_financial_budget_variance` |
| `int.claim_payments` | Payment category mapping | `vw_claims_expense_note`, `mart.claims_financial` |
| `int.claim_liability_valuation` | Liability component and movement calculations with tolerance checks | `vw_outstanding_claims_liability_note`, `vw_actuarial_valuation_reconciliation` |
| `int.investment_income_mapped` | Investment income account mapping to financial statement lines | `vw_financial_income_expenses`, `vw_financial_cash_flows` |

## Performance Indicator Mapping

Performance indicators will be derived from operational, finance, HR/FTE, conformance, and reporting obligation data.

| Indicator | Main source | Supporting source | Planned curated output |
| --- | --- | --- | --- |
| Serious injury incidence rate | `int.incidents` | `int.hr_fte_reference` | `vw_statement_of_performance` |
| Rehabilitation conformance rating | `int.conformance_assessments` | None | `vw_statement_of_performance` |
| Claims management conformance rating | `int.conformance_assessments` | None | `vw_statement_of_performance` |
| Asset-to-liability ratio | `int.general_ledger_mapped` | `int.claim_liability_valuation` | `vw_statement_of_performance` |
| Reporting obligations completed by due date | `int.reporting_obligations` | `int.reporting_requests` | `vw_statement_of_performance` |

## FOI-Style Extract Mapping

FOI-style outputs must use curated and de-identified data.

| Input | Control | Planned output |
| --- | --- | --- |
| `int.claims` | Remove direct worker identifiers and source-system claim identifiers unless approved | `vw_foi_extract_deidentified` |
| `int.claim_payments` | Aggregate payment values where required | `vw_foi_extract_deidentified` |
| Organisation keys in `int.*` tables | Group to safe agency or business-unit reporting level | `vw_foi_extract_deidentified` |
| `int.incidents` | Apply small-count suppression | `vw_foi_extract_deidentified` |
| `int.reporting_requests` | Retain request and disclosure review status | `vw_reporting_obligation_status` |

## Lineage Checks

Each final output should be traceable back to raw source extracts:

- Excel financial pack tables should trace to finance, budget, payment, investment income, and valuation extracts.
- Power BI pages should trace to curated claims, payments, return-to-work, performance, data quality, and reporting obligation views.
- FOI-style extracts should trace to curated de-identified views and documented suppression rules.
- SQL load audit, quality, and reconciliation outputs should trace to source file names, extract dates, reporting periods, and load batch identifiers.
