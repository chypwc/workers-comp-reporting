# Day 4 Curated Layer Design

## Purpose

Day 4 creates the curated SQL layer used by the final Excel financial pack, Power BI dashboard, FOI-style extract, and interview demonstration queries.

The curated layer should:

- use conformed `int` tables as the main source;
- use `stg.agencies_workplaces_reference` as the temporary organisation lookup until a formal organisation dimension is created;
- avoid direct worker identifiers and raw source-system identifiers in broad reporting views;
- preserve enough generated keys for traceability and joins;
- expose reporting-ready fields, measures, flags, and caveats;
- keep Excel, Power BI, and FOI outputs away from raw or staging tables.

## Curated Layer Rules

| Rule | Application |
| --- | --- |
| Use `int.*` as the default source | Marts and views should not read from `raw.*` directly. |
| Use `stg.agencies_workplaces_reference` only for organisation names | Current `int` layer has organisation keys but no organisation dimension table. |
| Keep generated keys | Use `claim_key`, `incident_key`, `payment_key`, `agency_key`, `business_unit_key`, and `workplace_key` for joins and lineage. |
| Exclude direct worker identifiers | Do not expose `source_worker_id`, `employee_number`, or raw worker identifiers in reporting views. |
| Respect duplicate payment treatment | Use `payment_reconciliation_include_flag = 1` for financial claim cost reporting. |
| Retain review flags | Carry classification, duplicate, privacy, and mapping review flags into marts where they are useful for caveats. |
| Keep FOI output aggregated and suppressed | Apply small-count suppression before external-style release. |

## Main Source Tables

### Operational Claims Sources

| Source table | Main grain | Main use |
| --- | --- | --- |
| `int.claims` | One row per claim | Claim profile, claim type, status, liability status, injury type, lost time, days lost. |
| `int.incidents` | One row per incident | Incident date, reported date, serious incident flag, incident status, report lag, injury type. |
| `int.claim_status_history` | One row per claim status event | Claim lifecycle and current/history checks. |
| `int.injury_management_cases` | One row per injury management case | Return-to-work, case status, intervention type, review timing. |
| `int.claim_payments` | One row per payment transaction | Claim cost, payment category, GST, recovery, duplicate treatment. |

Required operational fields:

- keys: `claim_key`, `incident_key`, `worker_key`, `agency_key`, `business_unit_key`, `workplace_key`;
- dates: `claim_lodgement_date`, `claim_accepted_date`, `claim_closed_date`, `incident_date`, `incident_reported_date`, `payment_date`;
- classifications: `claim_status_reporting`, `claim_type_reporting`, `liability_status_reporting`, `injury_type_reporting`, `injury_type_group`, `payment_category_reporting`, `payment_category_group`;
- measures: `days_lost_to_date`, `claim_cost_amount`, `payment_amount`, `recovery_amount`, `net_payment_amount`, `gst_amount`;
- flags: `lost_time_flag`, `serious_incident_flag`, `classification_review_required_flag`, `payment_reconciliation_include_flag`.

### Finance And Valuation Sources

| Source table | Main grain | Main use |
| --- | --- | --- |
| `int.general_ledger_mapped` | One row per ledger transaction | Income and expenses, assets and liabilities, suspense review. |
| `int.budget_mapped` | One row per budget line | Budget versus actual reporting. |
| `int.investment_income_mapped` | One row per investment income transaction | Investment income reporting. |
| `int.claim_liability_valuation` | One row per valuation component/cohort | Outstanding claims liability and actuarial-support movement. |

Required finance fields:

- keys: `ledger_key`, `budget_key`, `investment_income_key`, `valuation_key`, `agency_key`, `business_unit_key`;
- statement fields: `statement_name`, `statement_section`, `statement_line`, `normal_balance`, `display_order`;
- amounts: `debit_amount`, `credit_amount`, `net_amount`, `statement_amount`, `budget_amount`, `statement_budget_amount`, `income_amount`;
- valuation fields: `accident_year`, `development_year`, `liability_component_reporting`, `paid_claims_amount`, `opening_net_outstanding_liability`, `closing_net_outstanding_liability`, `movement_net_outstanding_liability`;
- flags: `classification_review_required_flag`, `account_mapping_review_required_flag`.

### Performance, Governance, And Reporting Sources

| Source table | Main grain | Main use |
| --- | --- | --- |
| `int.hr_fte_reference` | One row per workplace FTE period | FTE denominators for performance indicators. |
| `int.conformance_assessments` | One row per assessment | Claims management, rehabilitation, privacy, and data quality conformance. |
| `int.reporting_requests` | One row per reporting request | FOI-style, partner, operational, finance, and regulatory request tracking. |
| `int.reporting_obligations` | One row per obligation | Reporting obligation status, timeliness, and approval controls. |

Required governance/performance fields:

- denominators: `headcount`, `fte`;
- conformance: `assessment_type`, `assessment_group`, `conformance_score`, `target_score`, `meets_target_flag`, `below_target_flag`;
- requests: `request_type_reporting`, `request_group`, `request_status_reporting`, `personal_information_requested_flag`, `disclosure_review_required_flag`, `approved_for_release_flag`;
- obligations: `obligation_type_reporting`, `obligation_group`, `submission_status_reporting`, `submitted_flag`, `submitted_on_time_flag`, `overdue_flag`, `approval_required_flag`, `approved_flag`.

### Organisation Lookup

Until a separate `int` or `dim` organisation table is created, marts should use:

```sql
SELECT DISTINCT
    agency_key,
    agency_reporting_name,
    business_unit_key,
    business_unit_reporting_name,
    workplace_key,
    workplace_reporting_name,
    workplace_type,
    workplace_region
FROM stg.agencies_workplaces_reference
WHERE load_batch_id = @load_batch_id
```

Important: because this table has one row per workplace, any agency-level lookup must use `DISTINCT` or group correctly to avoid multiplying claim rows.

## Planned Curated Objects

### `mart.claims_operational`

Purpose: broad operational claims mart for Power BI and management reporting.

Main sources:

- `int.claims`;
- `int.incidents`;
- `int.injury_management_cases`;
- `stg.agencies_workplaces_reference`.

Suggested grain: one row per claim.

Required information:

- claim keys and organisation keys;
- claim dates and incident dates;
- claim status, type, liability status;
- injury type and injury group;
- serious incident flag;
- lost-time flag and days lost;
- return-to-work plan and achieved flags;
- classification review flags.

Consistency checks:

- row count should match `int.claims`;
- every claim should have `claim_key`;
- missing `incident_key` should be explained;
- missing `agency_key`, `business_unit_key`, or `workplace_key` should be counted;
- no direct worker identifiers should be exposed.

### `mart.claims_financial`

Purpose: claim cost mart for financial analysis, Excel note support, and Power BI financial page.

Main sources:

- `int.claims`;
- `int.claim_payments`;
- `int.claim_liability_valuation`;
- `stg.agencies_workplaces_reference`.

Suggested grain: one row per claim, with aggregated payment values.

Required information:

- claim and organisation keys;
- claim status and injury group;
- total paid claim cost;
- total gross payment amount;
- total recoveries;
- total GST amount;
- total net payment amount;
- payment row count;
- high-cost claim flag;
- classification and duplicate review flags.

Consistency checks:

- payment totals should use `payment_reconciliation_include_flag = 1`;
- total paid claim cost should reconcile to payment-to-ledger and valuation reconciliation logic within tolerance;
- high-cost threshold should match the P90 claim cost logic from Day 3;
- payment duplicate review rows should remain visible through flags, not silently hidden.

### Financial Statement Views

Purpose: annual-report-style financial tables for Excel.

Planned views:

- `vw_financial_income_expenses`;
- `vw_financial_assets_liabilities`;
- `vw_financial_cash_flows`;
- `vw_financial_budget_variance`;
- `vw_claims_expense_note`;
- `vw_outstanding_claims_liability_note`;
- `vw_actuarial_valuation_reconciliation`.

Main sources:

- `int.general_ledger_mapped`;
- `int.budget_mapped`;
- `int.investment_income_mapped`;
- `int.claim_payments`;
- `int.claim_liability_valuation`;
- reconciliation outputs in `recon.reconciliation_result` where useful for caveats.

Consistency checks:

- financial statement views should use `statement_amount` and `statement_budget_amount`;
- credit-normal accounts should display as positive where reporting requires positive income/recovery values;
- suspense and review lines should remain visible;
- valuation note totals should match Day 3 valuation reconciliation;
- investment income should use financial statement metadata from `int.investment_income_mapped`, not hard-coded view labels;
- actuarial valuation reconciliation should expose the latest valuation reconciliation run for each reporting period;
- Excel exports should trace back to view names.

### Performance Views

Purpose: statement-of-performance style output and Power BI performance page.

Planned view:

- `vw_statement_of_performance`.

Main sources:

- `int.incidents`;
- `int.hr_fte_reference`;
- `int.injury_management_cases`;
- `int.conformance_assessments`;
- `int.reporting_obligations`;
- `int.general_ledger_mapped`;
- `int.claim_liability_valuation`;
- `map.performance_indicator_method_map`.

Consistency checks:

- all denominators should be greater than zero;
- performance indicator formulas should match `map.performance_indicator_method_map`;
- serious injury incidence rate should use FTE;
- return-to-work rate should use cases requiring RTW tracking;
- obligations on-time rate should use due obligations as denominator.

### Data Quality And Obligation Views

Purpose: Power BI data quality page, reporting obligation monitoring, and portfolio audit trail.

Planned views:

- `vw_load_audit_summary`;
- `vw_data_quality_summary`;
- `vw_source_reconciliation_summary`;
- `vw_reporting_obligation_status`.

Main sources:

- `dq.load_batch`;
- `dq.load_file_audit`;
- `dq.data_quality_check_run`;
- `dq.data_quality_check_result`;
- `recon.reconciliation_run`;
- `recon.reconciliation_result`;
- `int.reporting_obligations`;
- `int.reporting_requests`.

Consistency checks:

- latest check runs should be selected clearly;
- pass and review counts should not double-count old runs unless history is intended;
- reconciliation summaries should distinguish financial reconciliation from input-validity checks;
- obligation status should separate overdue, under review, draft, submitted, and not due.

### FOI-Style Extract View

Purpose: controlled example extract for external or FOI-style request handling.

Planned view:

- `vw_foi_extract_deidentified`.

Main sources:

- `int.claims`;
- `int.incidents`;
- `int.claim_payments` aggregated to safe groups;
- `int.reporting_requests`;
- `stg.agencies_workplaces_reference`.

Required controls:

- exclude `source_worker_id`, `employee_number`, raw worker identifiers, and direct claim identifiers;
- group by safe fields such as agency, injury group, claim type, and period;
- suppress grouped counts from 1 to 4;
- suppress related amount fields where small counts are suppressed;
- include caveat fields such as `suppression_applied_flag`.

## Day 4 Build Order

1. Create mart schema and any missing reporting folders.
2. Build `mart.claims_operational`.
3. Build operational summary views.
4. Build `mart.claims_financial`.
5. Build claim financial and liability insight views.
6. Build financial statement views.
7. Build performance views.
8. Build data quality, reconciliation, and obligation views.
9. Build FOI-style de-identified view.
10. Create reporting query scripts for Excel, Power BI validation, FOI sample, and interview demo.
11. Validate row counts and totals.
12. Update `docs/transformation_logic.md`.

## Current Build Status

The curated view layer is now complete through performance, data quality, reconciliation, reporting obligations, and FOI-style de-identification.

- `vw_statement_of_performance` validates seven performance indicators.
- `vw_data_quality_summary` separates expected review records from unexpected review records.
- `vw_source_reconciliation_summary` uses the latest reconciliation run per reporting period and reconciliation category.
- `vw_reporting_obligation_status` summarizes overdue, on-time, approval, and review-required obligation groups.
- `vw_foi_extract_deidentified` applies small-count suppression, suppresses related counts and amounts, and excludes direct identifier columns.
- The latest FOI validation passed with zero suppressed-group exposures and zero exposed identifier columns.

## Before Writing Day 4 SQL

Check the following before each mart/view is created:

- Does the view expose direct identifiers? If yes, remove them unless it is a restricted technical view.
- Does it read from `raw.*`? If yes, move the logic to `stg`, `int`, or `mart`.
- Does it multiply rows through a reference table join? If yes, use a distinct lookup or aggregate before joining.
- Does it use the correct payment duplicate treatment? For claim cost reporting, use `payment_reconciliation_include_flag = 1`.
- Does the output have a clear grain? One row per claim, payment category, statement line, obligation, or KPI.
- Can the output be traced back to the source table and load batch?
- Are review-required rows visible as caveats rather than hidden?
