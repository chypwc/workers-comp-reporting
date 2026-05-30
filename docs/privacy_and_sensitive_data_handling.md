# Privacy and Sensitive Data Handling

## Purpose

This document describes how the project handles sensitive workers' compensation and work safety data.

All claim-level data in this project is synthetic. However, the project treats the data as sensitive to demonstrate public-sector data handling discipline, privacy-aware reporting, and controlled disclosure practices.

## Privacy Position

- No real worker, claim, injury, payment, or medical data is used.
- Synthetic data should still be handled as if it were sensitive.
- Direct identifiers should not appear in final reports.
- FOI-style extracts should use de-identified or aggregated data.
- Small-count suppression should be applied where re-identification risk exists.
- Raw source extracts should be separated from curated reporting outputs.

## Sensitive Data Categories

| Data category | Sensitivity | Handling approach |
| --- | --- | --- |
| Worker identifiers | High | Use only in raw and staging layers; replace with surrogate keys in reporting |
| Psychological injury flag | High | Use only in aggregate reporting unless specifically required |
| Serious injury flag | High | Aggregate and suppress small counts where needed |
| Claim status | Medium | Use in operational reporting; avoid exposing identifiable records externally |
| Return-to-work status | Medium to high | Aggregate for external reporting; use caution in detailed internal reporting |
| Days lost | Medium to high | Report in aggregate or by safe grouping |
| Payment amount | Medium to high | Report by category, period, or agency; avoid identifiable payment-level extracts externally |
| Claim liability valuation | Medium to high | Use in financial reporting and reconciliation; document caveats |
| Agency and workplace | Medium | Safe for internal reporting; consider aggregation for external reporting |
| Reporting request details | Medium | Track request metadata; avoid storing unnecessary personal details |

## Direct Identifiers

Direct identifiers should not appear in Power BI report pages, Excel financial pack outputs, or FOI-style extracts.

Examples of direct identifiers:

- worker name;
- employee number;
- email address;
- phone number;
- home address;
- date of birth;
- tax file number;
- medical certificate details.

This project should avoid generating most direct identifiers. If a synthetic worker identifier is needed for source-system realism, it should be replaced by a reporting-safe surrogate key in curated outputs.

## Indirect Identifiers

Indirect identifiers may increase re-identification risk when combined.

Examples include:

- agency;
- workplace;
- injury type;
- psychological injury flag;
- incident date;
- claim status;
- days lost;
- payment amount;
- return-to-work date.

These fields can be useful for analysis, but external or FOI-style outputs should aggregate or suppress detail where counts are small.

## Reporting Layer Rules

| Layer | Privacy rule |
| --- | --- |
| Raw extracts | Preserve source values for lineage, but restrict access |
| Staging tables | Keep source identifiers only where needed for transformation |
| Conformed tables | Replace direct worker identifiers with surrogate reporting keys |
| Curated marts and views | Exclude direct identifiers by default |
| Power BI report | Use aggregated or de-identified reporting views |
| Excel financial pack | Use financial totals and note-style summaries, not identifiable worker records |
| FOI-style extract | Use de-identified, aggregated, and suppressed outputs |

## FOI-Style Disclosure Controls

FOI-style extracts should apply the following controls:

- remove direct worker identifiers;
- use surrogate claim keys where record-level output is unavoidable;
- aggregate by safe reporting groups where possible;
- suppress small counts;
- document filters, date ranges, exclusions, and assumptions;
- document disclosure review status;
- record the request type, due date, owner, and approval status.

Suggested small-count suppression rule:

```text
If a reported group has fewer than 5 claims, suppress the count and related measures.
```

Example display:

| Actual count | FOI-style display |
| ---: | --- |
| 0 | 0 |
| 1-4 | Suppressed |
| 5 or more | Actual count |

## Power BI Privacy Rules

The Power BI report should:

- use curated SQL views or marts only;
- exclude worker names and direct employee identifiers;
- use `worker_key` or `claim_key` only where needed;
- avoid payment-level detail that could identify a worker;
- show psychological injury and serious injury information in aggregate;
- include filters that support analysis without exposing unnecessary detail.

## Excel Financial Pack Privacy Rules

The Excel annual-report-style financial pack should:

- show financial totals, subtotals, and note-style summaries;
- avoid claim-level worker details;
- use aggregated claim payment categories;
- include caveats for data quality and valuation uncertainty;
- clearly state that actuarial-support content is not a certified valuation.

## Access Assumptions

In a production-style environment:

- the SharePoint raw extract library would have restricted access;
- only authorised reporting staff would access raw sensitive extracts;
- SQL raw and staging tables would have more restricted access than curated reporting views;
- external outputs would require review before release;
- FOI-style extracts would require disclosure review and approval.

In this local portfolio project:

- all data is synthetic;
- `data/raw_excel/` simulates the controlled SharePoint raw extract library;
- privacy controls are documented and demonstrated for role alignment.

## Privacy Acceptance Checks

- [ ] Direct worker identifiers are excluded from curated reporting views.
- [ ] Power BI pages do not show worker names or direct employee identifiers.
- [ ] Excel financial pack uses financial totals and summaries only.
- [ ] FOI-style extract removes direct identifiers.
- [ ] FOI-style extract applies small-count suppression.
- [ ] Sensitive fields are documented in the data dictionary.
- [ ] Reporting caveats explain privacy and disclosure assumptions.
