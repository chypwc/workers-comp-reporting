# SQL Staging Design

## Purpose

This document defines the SQL staging approach for the synthetic workers' compensation data custody, reporting, and analytics project.

The SQL layer is the controlled reporting source of truth after raw Excel extracts have landed in SharePoint and been copied to the local project folder.

The SQL design supports:

- data custody and source traceability;
- repeatable loading of raw Excel extracts;
- typed staging tables;
- standardisation and conformance;
- data quality checks;
- reconciliation checks;
- curated reporting marts and views;
- Excel financial reporting outputs;
- Power BI reporting outputs;
- FOI-style controlled extracts.

## SQL Layering

The project uses a layered SQL approach.

```text
SharePoint raw Excel extracts
        ↓
raw schema
        ↓
stg schema
        ↓
int schema
        ↓
mart schema and reporting views
        ↓
Excel / Power BI Dataflows / Power BI / FOI-style extract
```

## Power BI Consumption Architecture

Power BI consumes the curated SQL layer through Power BI Dataflow Gen1 rather than connecting directly to raw source extracts.

```text
SQL Server on desktop: EIGEN
        ↓
WorkersCompReporting curated SQL views
        ↓
On-premises data gateway: EIGEN-SQL-Gateway
        ↓
Power BI Dataflow Gen1 entities
        ↓
Power BI Desktop semantic model
        ↓
Power BI report
```

The SQL Server objects are developed and validated in SQL Server Management Studio. The gateway allows the Power BI service to refresh Dataflow Gen1 entities from the local SQL Server. Dataflow Gen2 is not used because it is disabled in the current workspace.

Implemented dataflows:

| Dataflow | SQL view group |
| --- | --- |
| `df_claims_operations` | Claims operational and return-to-work summary views |
| `df_claims_financial` | Claims financial, claims expense note, and trend/liability insight views |
| `df_performance_governance` | Performance, reconciliation, data quality, reporting obligation, and load audit views |
| `df_financial_reporting` | Financial statement, budget variance, liability note, and valuation reconciliation views |

Power BI Desktop imports from these Dataflows and builds DAX measures and report pages from the imported entities.

## Schemas

| Schema | Purpose |
| --- | --- |
| `raw` | Source-shaped landing tables. Preserve the Excel extract fields as received. |
| `stg` | Typed staging tables. Convert raw text values into usable dates, numbers, booleans, and standard source fields. |
| `int` | Integrated/conformed tables. Join related sources, standardise codes, and apply business logic. |
| `mart` | Curated reporting tables or views for Excel, Power BI, and FOI-style outputs. |
| `map` | Mapping tables for financial statement lines, payment categories, claim statuses, injury groups, and reporting classifications. |
| `dq` | Data quality rule results, reconciliation results, and load audit outputs. |

## Raw Tables

Raw tables should keep source columns close to the Excel files. They should also include load metadata.

| Raw Table | Source Extract |
| --- | --- |
| `raw.agencies_workplaces_reference` | `agencies_workplaces_reference_202506_20250703.xlsx` |
| `raw.worker_reference` | `worker_reference_202506_20250703.xlsx` |
| `raw.hr_fte_reference` | `hr_fte_reference_202506_20250703.xlsx` |
| `raw.incident_extract` | `incident_extract_202506_20250703.xlsx` |
| `raw.claims_extract` | `claims_extract_202506_20250703.xlsx` |
| `raw.claim_status_history` | `claim_status_history_202506_20250703.xlsx` |
| `raw.injury_management_cases` | `injury_management_cases_202506_20250703.xlsx` |
| `raw.claim_payments` | `claim_payments_202506_20250703.xlsx` |
| `raw.general_ledger` | `general_ledger_202506_20250703.xlsx` |
| `raw.investment_income` | `investment_income_202506_20250703.xlsx` |
| `raw.budget_extract` | `budget_extract_202506_20250703.xlsx` |
| `raw.claim_liability_valuation` | `claim_liability_valuation_202506_20250703.xlsx` |
| `raw.conformance_assessments` | `conformance_assessments_202506_20250703.xlsx` |
| `raw.reporting_requests` | `reporting_requests_202506_20250703.xlsx` |
| `raw.reporting_obligations` | `reporting_obligations_202506_20250703.xlsx` |

## Load Metadata

Every raw table should include the following load metadata fields.

| Field | Purpose |
| --- | --- |
| `load_batch_id` | Groups records loaded in the same run. |
| `loaded_at` | Timestamp when the row was loaded into SQL. |
| `source_file_name` | Name of the Excel file loaded. |
| `source_sheet_name` | Excel worksheet loaded. |
| `source_row_number` | Row number from the source worksheet if available. |
| `source_file_hash` | Optional file hash for detecting file changes. |
| `load_status` | Load status, such as `Loaded`, `Rejected`, or `Loaded With Warnings`. |

## Staging Tables

Staging tables convert raw source-shaped rows into typed and standardised fields.

Examples:

| Staging Table | Purpose |
| --- | --- |
| `stg.agencies_workplaces_reference` | Typed agency, business unit, and workplace reference data. |
| `stg.worker_reference` | Typed worker reference data with reporting-safe worker surrogate. |
| `stg.incident_extract` | Typed incident records. |
| `stg.claims_extract` | Typed claim records. |
| `stg.claim_status_history` | Typed claim status events. |
| `stg.injury_management_cases` | Typed injury management and return-to-work records. |
| `stg.claim_payments` | Typed payment transactions. |
| `stg.general_ledger` | Typed finance ledger rows. |
| `stg.budget_extract` | Typed budget rows. |
| `stg.claim_liability_valuation` | Typed actuarial-support valuation rows. |
| `stg.reporting_requests` | Typed reporting request records. |
| `stg.reporting_obligations` | Typed reporting obligation records. |
| `stg.conformance_assessments` | Typed conformance and assurance assessment records. |
| `stg.hr_fte_reference` | Typed official headcount and FTE denominator records. |

## Integrated Tables

Integrated tables combine multiple sources into conformed analytical structures.

| Integrated Table | Purpose |
| --- | --- |
| `int.claims` | Claims joined to generated keys and controlled claim, liability, and injury classifications. |
| `int.incidents` | Incidents joined to generated keys and controlled incident and injury classifications. |
| `int.claim_status_history` | Claim status movement and lifecycle events. |
| `int.injury_management_cases` | Injury management and return-to-work cases joined to claim and worker keys. |
| `int.claim_payments` | Payments joined to claim and organisation keys with payment category mapping and net cost calculations. |
| `int.general_ledger_mapped` | Ledger rows mapped to reporting accounts and financial statement lines. |
| `int.budget_mapped` | Budget rows mapped to financial statement lines for actual versus budget reporting. |
| `int.investment_income_mapped` | Investment income rows mapped to financial statement lines for income and cash flow reporting. |
| `int.claim_liability_valuation` | Valuation rows prepared for outstanding liability reporting and actuarial-support reconciliation. |
| `int.reporting_requests` | Reporting requests prepared for FOI-style and disclosure-control reporting. |
| `int.reporting_obligations` | Reporting obligations prepared for obligation status monitoring. |
| `int.conformance_assessments` | Conformance assessments prepared for assurance and performance reporting. |
| `int.hr_fte_reference` | Official headcount and FTE denominators prepared for performance indicators. |

## Mapping Tables

Mapping tables should be small, auditable, and easy to explain.

### Entity Key Maps

Raw extracts may contain both business-facing reference numbers and source-system technical identifiers. The SQL workflow preserves those values in the raw layer for custody and audit, then creates internal surrogate keys before staging and integration.

The project uses `map.*_key_map` tables to assign keys such as:

- `worker_key`;
- `agency_key`;
- `business_unit_key`;
- `workplace_key`;
- `incident_key`;
- `claim_key`;
- `case_key`;
- `payment_key`;
- `ledger_key`;
- `budget_key`;
- `valuation_key`;
- `reporting_request_key`;
- `reporting_obligation_key`.

From staging onward, joins should use these generated keys wherever practical. Source identifiers and business-facing numbers should remain available for lineage and exception investigation, but should not be exposed in curated reporting outputs.

| Mapping Table | Purpose |
| --- | --- |
| `map.operational_classification_map` | Standard claim status, claim type, liability status, incident status, injury type, and psychological or physical mappings. |
| `map.payment_category_map` | Claim payment category mapping. |
| `map.financial_statement_line_map` | General ledger, budget, and investment income account to financial statement line mapping. |
| `map.reporting_privacy_classification_map` | Reporting request, disclosure, sensitive-field, and FOI-style classification mapping. |
| `map.performance_indicator_method_map` | Performance indicator definitions and calculation methods. |

## Data Quality Tables

| Table | Purpose |
| --- | --- |
| `dq.load_batch` | Batch-level load custody information. |
| `dq.load_file_audit` | File-level load results. |
| `dq.data_quality_check_run` | Data quality run header and status. |
| `dq.data_quality_check_result` | Data quality rule outcomes by source and rule. |
| Planned reconciliation result table | Reconciliation checks between sources. |
| Planned privacy review view or extract | FOI-style privacy and suppression checks. |

## Curated Marts And Views

Curated marts and views should be the only SQL source used by Excel, Power BI Dataflows, and FOI-style outputs.

Examples:

| Mart or View | Purpose |
| --- | --- |
| `mart.claims_operational` | Operational claims reporting. |
| `mart.claims_financial` | Payment, recoveries, and claim cost reporting. |
| `mart.financial_statements` | Annual-report-style financial tables. |
| `mart.performance_indicators` | Statement of performance and KPI reporting. |
| `mart.data_quality` | Data quality and reconciliation reporting. |
| `mart.reporting_obligations` | Reporting obligation and request tracking. |
| `mart.foi_extract_deidentified` | Controlled FOI-style de-identified extract. |

## Design Rules

- Raw tables should preserve source values.
- Staging tables should type and lightly standardise data.
- Integrated tables should apply joins, mappings, and business logic.
- Curated marts should be reporting-ready and privacy-aware.
- Excel and Power BI Dataflows should not connect directly to raw tables.
- FOI-style outputs should not include direct worker identifiers.
- Financial tables should be traceable back to source extracts and mapping tables.
- Actuarial-support outputs should be labelled as support and reconciliation, not certified valuation.

## SQL Script Structure

The SQL implementation is split into small, focused scripts so each file stays manageable and easy to test. The folders follow the production workflow from administration, raw loading, staging, mapping, integration, quality checks, reconciliation, marts, and reporting queries.

```text
sql/
  00_admin/
  01_raw/
  02_staging/
  03_mapping/
  04_integration/
  05_quality/
  06_reconciliation/
  07_marts/
  08_reporting_queries/
```

## Planned SQL Scripts

| Script | Purpose |
| --- | --- |
| `sql/00_admin/00_create_database_and_schemas.sql` | Create database-level setup and schemas. |
| `sql/00_admin/01_create_load_audit_tables.sql` | Create load audit and load batch tables. |
| `sql/01_raw/01_create_raw_reference_tables.sql` | Create raw reference and workforce tables. |
| `sql/01_raw/02_create_raw_operational_tables.sql` | Create raw incident, claim, status history, injury management, and payment tables. |
| `sql/01_raw/03_create_raw_finance_tables.sql` | Create raw ledger, budget, investment income, and valuation tables. |
| `sql/01_raw/04_create_raw_governance_tables.sql` | Create raw conformance, request, and obligation tables. |
| `sql/02_staging/01_create_stg_reference_tables.sql` | Create typed staging reference and workforce tables. |
| `sql/02_staging/02_create_stg_operational_tables.sql` | Create typed staging operational tables. |
| `sql/02_staging/03_create_stg_finance_tables.sql` | Create typed staging finance and valuation tables. |
| `sql/02_staging/04_create_stg_governance_tables.sql` | Create typed staging governance and reporting tables. |
| `sql/03_mapping/01_create_mapping_tables.sql` | Create controlled mapping and entity key-map tables. |
| `sql/03_mapping/02_insert_mapping_seed_data.sql` | Insert mapping seed data for statuses, categories, financial statement lines, cash flow lines, and performance indicators. |
| `sql/03_mapping/03_build_entity_key_maps.sql` | Build SQL-created surrogate keys from the current raw load. |
| `sql/04_integration/01_create_int_claims_tables.sql` | Create integrated claims, lifecycle, injury management, and payment tables. |
| `sql/04_integration/02_create_int_finance_tables.sql` | Create integrated finance, budget, and valuation support tables. |
| `sql/04_integration/03_create_int_governance_tables.sql` | Create integrated reporting request and obligation tables. |
| `sql/04_integration/04_create_int_performance_tables.sql` | Create integrated performance indicator inputs. |
| `sql/05_quality/01_source_completeness_checks.sql` | Check source completeness, metadata, and row counts. |
| `sql/05_quality/02_key_and_relationship_checks.sql` | Check keys, uniqueness, and source relationships. |
| `sql/05_quality/03_claim_lifecycle_checks.sql` | Check incident, claim, payment, closure, and return-to-work lifecycle logic. |
| `sql/05_quality/04_privacy_classification_checks.sql` | Check sensitive fields, de-identification readiness, and FOI-style classification. |
| `sql/06_reconciliation/01_payment_to_ledger_reconciliation.sql` | Reconcile claim payment transactions to finance ledger claim payment, recovery, and GST lines. |
| `sql/06_reconciliation/02_budget_actual_reconciliation.sql` | Reconcile budget and actuals for financial reporting. |
| `sql/06_reconciliation/03_valuation_reconciliation.sql` | Reconcile paid claims and outstanding liability movements to valuation support data. |
| `sql/06_reconciliation/04_performance_indicator_reconciliation.sql` | Reconcile performance indicator source values and targets. |
| `sql/07_marts/01_claims_operational_marts.sql` | Create operational claims marts and views. |
| `sql/07_marts/02_claims_financial_marts.sql` | Create claims financial marts and views. |
| `sql/07_marts/03_financial_statement_views.sql` | Create annual-report-style financial statement views. |
| `sql/07_marts/04_performance_views.sql` | Create statement of performance and KPI views. |
| `sql/07_marts/05_data_quality_and_obligations_views.sql` | Create data quality, request, and obligation reporting views. |
| `sql/07_marts/06_foi_extract_view.sql` | Create FOI-style de-identified controlled extract view. |
| `sql/08_reporting_queries/01_excel_financial_pack_queries.sql` | Provide query outputs for Excel financial pack tables. |
| `sql/08_reporting_queries/02_powerbi_validation_queries.sql` | Provide validation queries for Power BI totals. |
| `sql/08_reporting_queries/03_foi_sample_query.sql` | Provide sample FOI-style extract query. |
| `sql/08_reporting_queries/04_interview_demo_queries.sql` | Provide high-signal interview demonstration queries. |

## Script Size Guidance

- Keep each SQL script focused on one layer or topic.
- Prefer several readable scripts over one large script.
- Put reusable mappings in `sql/03_mapping/`.
- Put checks that write results into `dq` tables in `sql/05_quality/` or `sql/06_reconciliation/`.
- Put reporting-ready objects only in `sql/07_marts/`.
- Use `sql/08_reporting_queries/` for portfolio/demo queries that read from curated marts or views.
