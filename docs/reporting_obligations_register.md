# Reporting Obligations Register

## Purpose

This document explains how reporting obligations are represented, transformed, monitored, and surfaced in the portfolio outputs.

The register demonstrates governance reporting: due dates, submission status, approval controls, classification review, and follow-up items.

## Source And Transformation Path

```text
raw.reporting_obligations
        |
        v
stg.reporting_obligations
        |
        v
map.reporting_obligation_key_map
        |
        v
int.reporting_obligations
        |
        v
dbo.vw_reporting_obligation_status
        |
        v
Excel governance summary and Power BI Governance & Controls page
```

The conformed table is created in:

```text
sql/04_integration/03_create_int_governance_tables.sql
```

The curated view is created in:

```text
sql/07_marts/05_data_quality_and_obligations_views.sql
```

## Register Fields

| Field group | Examples | Purpose |
| --- | --- | --- |
| Identity and lineage | `reporting_obligation_key`, `load_batch_id`, `reporting_period` | Controlled SQL keys and batch traceability. |
| Obligation description | `obligation_name`, `obligation_type_reporting`, `obligation_group` | Business-facing classification for dashboards and governance review. |
| Ownership and timing | owner fields, `due_date`, `extract_date` | Monitoring responsibility and due-date status. |
| Submission status | `submission_status_reporting`, `submitted_flag`, `submitted_on_time_flag`, `overdue_flag` | Tracks draft, not due, submitted, under review, and overdue obligations. |
| Approval controls | `approval_required_flag`, `approval_status_raw`, `approved_flag`, `approval_control_issue_flag` | Flags approval workflow exceptions. |
| Classification review | `classification_review_required_flag` | Identifies records needing classification or status review. |

## Obligation Groups

| Obligation type | Obligation group |
| --- | --- |
| Financial reporting | Financial Reporting |
| Regulatory submission | Regulatory and National Reporting |
| National body submission | Regulatory and National Reporting |
| Partner report | Partner Reporting |
| Operational performance report | Operational Performance |

## Curated View Grain

`dbo.vw_reporting_obligation_status` returns one row per:

```text
reporting period
obligation group
obligation type
submission status
approval required flag
approval status
```

This grain is suitable for Power BI grouped status charts and Excel governance summaries.

## Curated Measures

| Measure | Meaning |
| --- | --- |
| `obligation_count` | Obligations in the grouped row. |
| `submitted_count` | Obligations submitted by the reporting cut-off. |
| `submitted_on_time_count` | Submitted obligations that met the due date. |
| `overdue_count` | Obligations overdue at the extract date. |
| `approval_required_count` | Obligations requiring approval workflow. |
| `approved_count` | Obligations approved at the extract date. |
| `approval_control_issue_count` | Submitted obligations with unresolved approval-control issues. |
| `classification_review_required_count` | Obligations needing classification review. |
| `obligation_review_required_flag` | Group-level flag where overdue, approval-control, or classification review issues exist. |

## Validated 2025-06 Summary

| Measure | Result |
| --- | ---: |
| Total obligations | 73 |
| Submitted obligations | 24 |
| Submitted on time | 18 |
| Overdue obligations | 3 |
| Approval required | 63 |
| Approved obligations | 19 |
| Approval control issues | 2 |
| Classification review required | 2 |
| Review-required groups | 5 |

## Review Focus

The validated review-required groups are:

| Obligation group | Obligation type | Status | Approval status | Count | Reason |
| --- | --- | --- | --- | ---: | --- |
| Financial Reporting | Financial reporting | Overdue | Under Review | 1 | Overdue obligation. |
| Partner Reporting | Partner report | Overdue | Draft | 1 | Overdue obligation. |
| Regulatory and National Reporting | Regulatory submission | Overdue | Draft | 1 | Overdue obligation. |
| Regulatory and National Reporting | Regulatory submission | Submitted | Under Review | 1 | Submitted but approval/classification control remains. |
| Financial Reporting | Financial reporting | Submitted | Under Review | 1 | Submitted but approval/classification control remains. |

## How It Appears In Outputs

| Output | Use |
| --- | --- |
| Excel financial and performance pack | Governance summary and caveat table. |
| Power BI Governance & Controls page | Obligation review groups KPI and reporting obligations by group/status. |
| Power BI validation SQL | Confirms obligation counts, overdue count, approval-control issues, and review groups. |
| Executive briefing | Shows that compliance monitoring is treated as a reporting output, not an afterthought. |

## Caveats

- This register is synthetic and designed for demonstration.
- It supports reporting governance and follow-up prioritisation.
- It does not replace a production compliance system of record.
- Formal stakeholder publication would require obligation owner review and approval workflow confirmation.
