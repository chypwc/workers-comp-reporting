# FOI-Style Controlled Extract

## Purpose

This document explains the controlled FOI-style extract created for the Workers Compensation Reporting portfolio project. The extract demonstrates how a privacy-aware reporting output can be prepared from curated SQL views while keeping release approval separate from technical de-identification.

The extract is a synthetic portfolio demonstration. It is not a production FOI decision, legal disclosure assessment, or approval to release data.

## Source Query

The FOI-style extract is demonstrated through:

```text
sql/08_reporting_queries/03_foi_sample_query.sql
```

The query uses:

| Source | Purpose |
| --- | --- |
| `int.reporting_requests` | Request context, request status, disclosure review fields, release approval fields, and control issue flags. |
| `dbo.vw_foi_extract_deidentified` | Aggregated, de-identified, and small-count-suppressed claims extract. |

The query does not read from raw extracts, staging tables, worker reference tables, claim-level identifiers, payment-level identifiers, or incident-level identifiers.

## Reporting Scope

| Item | Value |
| --- | --- |
| Reporting period | `2025-06` |
| Request type | `FOI-style` |
| Request group | `External Disclosure` |
| Data requested | Claims count by agency and injury type |
| Output grain | Aggregated reporting period, agency key, business unit key, claim type group, claim status group, liability status group, injury type group, and psychological/physical group |

## Sample Request Context

The sample request selected by the query is intentionally a high-attention request because it has disclosure and classification control issues.

| Field | Value |
| --- | --- |
| Request reference | `REQ-2025-0004` |
| Received date | `2025-05-04` |
| Due date | `2025-05-18` |
| Completed date | `NULL` |
| Request status | `Overdue` |
| Priority | `High` |
| Requester type | `Public Request` |
| Business area | `Finance Reporting` |
| Personal information requested | `1` |
| Disclosure review required flag | `0` |
| Approved for release flag | `0` |
| Disclosure control issue flag | `1` |
| Classification review required flag | `1` |

Interpretation: the sample request should not be treated as release-approved. It is useful as a control demonstration because personal information was requested, the request is overdue, no release approval is recorded, and both disclosure-control and classification-review issues are present.

## Request-Level Release Controls

The rerun of `03_foi_sample_query.sql` returned the following FOI-style request control summary.

| Request status | FOI requests | Personal information requested | Disclosure review required | Approved for release | Disclosure control issues | Classification review required |
| --- | ---: | ---: | ---: | ---: | ---: | ---: |
| Completed | 11 | 11 | 10 | 10 | 1 | 1 |
| In Progress | 4 | 4 | 3 | 0 | 1 | 1 |
| Overdue | 4 | 4 | 3 | 0 | 1 | 1 |
| Received | 1 | 1 | 1 | 0 | 0 | 0 |

Key interpretation:

- There are 20 FOI-style external disclosure requests in the reporting period.
- All 20 requests involve personal information.
- 17 requests are marked as requiring disclosure review.
- 10 requests are approved for release.
- 3 request groups have disclosure-control issues.
- 3 request groups require classification review.

The technical extract can pass de-identification checks while the release-control status still requires review. The two controls are deliberately separated.

## Extract Fields

The controlled extract exposes only grouped and de-identified reporting fields.

| Field group | Included fields |
| --- | --- |
| Period and organisation grouping | `reporting_period`, `agency_key`, `business_unit_key` |
| Claim grouping | `claim_type_group`, `claim_status_group`, `liability_status_group` |
| Injury grouping | `injury_type_group`, `psychological_physical_group` |
| Aggregated measures | `claim_count`, `lost_time_claim_count`, `total_days_lost`, payment and recovery amounts, GST, net payment, total claim cost, classification review count |
| Disclosure controls | `suppression_applied_flag`, `disclosure_caveat` |

The extract excludes:

- worker names;
- employee identifiers;
- worker keys;
- source claim numbers;
- claim keys;
- payment keys;
- incident keys;
- raw-record identifiers;
- source-system identifiers.

## Small-Count Suppression

The extract applies small-count suppression where grouped claim count is between 1 and 4.

When suppression applies:

- `claim_count` is set to `NULL`;
- `lost_time_claim_count` is set to `NULL`;
- `total_days_lost` is set to `NULL`;
- payment, recovery, GST, net payment, and total claim cost amounts are set to `NULL`;
- `claim_classification_review_count` is set to `NULL`;
- `suppression_applied_flag` is set to `1`;
- `disclosure_caveat` explains that small-count suppression was applied.

This prevents suppressed rows from exposing counts, amounts, days lost, or review counts that could help infer a small group.

## Example Suppressed Output

The rerun returned multiple suppressed rows. A typical suppressed row has this pattern:

| Field | Example |
| --- | --- |
| Reporting period | `2025-06` |
| Agency key | `1` |
| Business unit key | `1` |
| Claim type group | `Lost Time` |
| Claim status group | `Open or Pending` |
| Liability status group | `Accepted` |
| Injury type group | `Physical Injury` |
| Claim count and measures | `NULL` |
| Suppression applied flag | `1` |
| Disclosure caveat | Small-count suppression applied because grouped claim count is between 1 and 4. |

## Example Unsuppressed Output

Unsuppressed rows keep aggregate values because the grouped claim count is 5 or above. For example:

| Field | Example |
| --- | --- |
| Reporting period | `2025-06` |
| Agency key | `1` |
| Business unit key | `1` |
| Claim type group | `Lost Time` |
| Claim status group | `Active` |
| Liability status group | `Accepted` |
| Injury type group | `Physical Injury` |
| Claim count | `9` |
| Lost-time claim count | `9` |
| Total days lost | `195` |
| Total claim cost amount | `160481.37` |
| Suppression applied flag | `0` |
| Disclosure caveat | No small-count suppression applied. |

## Validation Summary

The FOI-style validation query checks:

- grouped extract row count;
- suppressed and unsuppressed group counts;
- whether suppressed rows expose any protected counts or amounts;
- whether the view exposes direct identifier columns;
- request-level disclosure-control and classification-review counts.

The latest documented validation status for the FOI extract is:

| Validation check | Result |
| --- | --- |
| Grouped rows | 504 |
| Suppressed groups | 366 |
| Unsuppressed groups | 138 |
| Suppressed group exposures | 0 |
| Exposed identifier columns | 0 |
| Technical extract status | Technical extract pass |
| Release control status | Release controls require review |

If the query is rerun after data changes, refresh this section from the one-row `FOI sample validation` result set in `03_foi_sample_query.sql`.

## Interpretation Notes

The SQL query returns interpretation notes with the extract:

| Note area | Interpretation |
| --- | --- |
| Small-count suppression | Grouped claim counts from 1 to 4 are suppressed. Related count, days-lost, review-count, and amount fields are also suppressed. |
| De-identification | The extract does not expose worker, employee, claim, payment, incident, raw-record, or source-system identifier columns. |
| Disclosure review | Technical de-identification does not equal approval to release. FOI-style or personal-information requests still require authorised disclosure review. |
| Release approval | Rows should only be released where request governance, disclosure review, and release approval requirements are satisfied. |
| Portfolio caveat | This is a synthetic portfolio demonstration of privacy-aware extract design, not a production FOI decision or legal disclosure assessment. |

## Release Decision Position

The sample query demonstrates two different states:

| Control area | Status |
| --- | --- |
| Technical extract readiness | Passed, because the view is aggregated, suppressed, and excludes direct identifier columns. |
| Governance release readiness | Requires review, because some FOI-style requests have disclosure-control issues or classification-review requirements. |

Therefore, the extract is technically privacy-controlled, but the request-level release process still requires authorised review before any external release.

## Portfolio Explanation

In an interview or portfolio walkthrough, this FOI-style extract can be explained as:

> I created a governed FOI-style extract from curated SQL views rather than from raw records. The view removes direct identifiers, aggregates by safe reporting groups, and suppresses small groups from 1 to 4 by blanking both counts and related financial or days-lost measures. I also kept technical de-identification separate from release approval, so the extract can pass technical checks while still being blocked by disclosure-control or classification-review issues.

