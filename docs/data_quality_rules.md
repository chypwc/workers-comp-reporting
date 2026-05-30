# Data Quality Rules

## Purpose

This document defines the data quality, privacy, reconciliation, and reporting readiness checks for the project.

The rules are written in business language first. Later SQL scripts should implement these checks and store results in `dq_results`.

## Rule Categories

| Category | Purpose |
| --- | --- |
| Source receipt checks | Confirm files were received and loaded correctly |
| Completeness checks | Identify missing mandatory fields |
| Validity checks | Confirm values are valid and dates make sense |
| Consistency checks | Confirm related records agree across extracts |
| Mapping checks | Confirm source codes map to reporting categories |
| Reconciliation checks | Confirm operational, finance, payment, and valuation totals agree |
| Privacy checks | Confirm sensitive fields are protected in reporting outputs |
| Reporting obligation checks | Confirm requests and obligations have owners, due dates, and statuses |

## Source Receipt Checks

| Rule ID | Rule | Severity | Applies to |
| --- | --- | --- | --- |
| DQ-SRC-001 | Source file name must be populated | High | All raw extracts |
| DQ-SRC-002 | Source system must be populated | High | All raw extracts |
| DQ-SRC-003 | Extract date must be populated | High | All raw extracts |
| DQ-SRC-004 | Reporting period must be populated | High | All raw extracts |
| DQ-SRC-005 | Load batch ID must be populated | High | All raw extracts |
| DQ-SRC-006 | Row count must be recorded for each loaded file | Medium | All raw extracts |

## Completeness Checks

| Rule ID | Rule | Severity | Applies to |
| --- | --- | --- | --- |
| DQ-CMP-001 | Claim ID must be populated for claim records | High | Claims |
| DQ-CMP-002 | Incident date must be populated for incident records | High | Incidents |
| DQ-CMP-003 | Claim lodgement date must be populated for claim records | High | Claims |
| DQ-CMP-004 | Payment ID must be populated for payment records | High | Claim payments |
| DQ-CMP-005 | Payment amount must be populated for payment records | High | Claim payments |
| DQ-CMP-006 | Agency code must be populated where agency-level reporting is required | Medium | Claims, incidents, workers |
| DQ-CMP-007 | Workplace code must be populated where workplace-level reporting is required | Medium | Claims, incidents |
| DQ-CMP-008 | Reporting request must have a request type | High | Reporting requests |
| DQ-CMP-009 | Reporting obligation must have an owner | High | Reporting obligations |
| DQ-CMP-010 | Reporting obligation must have a due date | High | Reporting obligations |

## Date Validity Checks

| Rule ID | Rule | Severity | Applies to |
| --- | --- | --- | --- |
| DQ-DAT-001 | Incident date cannot be after claim lodgement date | High | Incidents, claims |
| DQ-DAT-002 | Claim accepted date cannot be before claim lodgement date | High | Claims |
| DQ-DAT-003 | Claim closed date cannot be before claim lodgement date | High | Claims |
| DQ-DAT-004 | Payment date cannot be before claim lodgement date | High | Claim payments, claims |
| DQ-DAT-005 | Return-to-work date cannot be before incident date | High | Return-to-work, incidents |
| DQ-DAT-006 | Extract date should not be before the reporting period end date unless documented | Medium | All raw extracts |
| DQ-DAT-007 | Valuation date must align to the financial reporting period | High | Claim liability valuation |

## Duplicate and Amendment Checks

| Rule ID | Rule | Severity | Applies to |
| --- | --- | --- | --- |
| DQ-DUP-001 | Source records should be uniquely identifiable within each extract | High | All raw extracts |
| DQ-DUP-002 | Duplicate claim records must be flagged | High | Claims |
| DQ-DUP-003 | Duplicate payment records must be flagged | High | Claim payments |
| DQ-DUP-004 | Amended records must retain a link to the original source record | Medium | Claims, payments, return-to-work |
| DQ-DUP-005 | Reversed or cancelled payments must be identified and handled consistently | High | Claim payments |

## Mapping Checks

| Rule ID | Rule | Severity | Applies to |
| --- | --- | --- | --- |
| DQ-MAP-001 | Agency codes must map to reporting agency names | High | Agencies, claims, incidents |
| DQ-MAP-002 | Workplace codes must map to reporting workplace names | Medium | Workplaces, claims, incidents |
| DQ-MAP-003 | Injury type codes must map to reporting injury categories | High | Incidents, claims |
| DQ-MAP-004 | Claim status codes must map to reporting claim statuses | High | Claims |
| DQ-MAP-005 | Payment category codes must map to reporting payment categories | High | Claim payments |
| DQ-MAP-006 | Ledger account codes must map to financial statement lines | High | Finance ledger |
| DQ-MAP-007 | Cash flow lines must map from approved ledger or transaction classifications | Medium | Finance ledger |
| DQ-MAP-008 | Performance indicators must have documented numerator, denominator, target, and source | High | Performance indicators |

## Claims and Payment Consistency Checks

| Rule ID | Rule | Severity | Applies to |
| --- | --- | --- | --- |
| DQ-CON-001 | Payments must link to a valid claim | High | Claim payments, claims |
| DQ-CON-002 | Claims with payments but missing claim records must be flagged | High | Claim payments, claims |
| DQ-CON-003 | Closed claims with payments after closure must be flagged for review | Medium | Claims, payments |
| DQ-CON-004 | Weekly compensation payments should link to lost-time claims | Medium | Claims, payments |
| DQ-CON-005 | High-cost claims should be flagged for review | Medium | Claims, payments |
| DQ-CON-006 | Psychological injury claims should be handled with heightened privacy awareness | High | Claims |

## Financial Reconciliation Checks

| Rule ID | Rule | Severity | Applies to |
| --- | --- | --- | --- |
| DQ-REC-001 | Claim payment totals must reconcile to finance ledger claim payment lines | High | Payments, finance ledger |
| DQ-REC-002 | Budget, actual, prior year, and variance calculations must be internally consistent | High | Budget, finance ledger |
| DQ-REC-003 | Income and expense totals must reconcile to mapped ledger lines | High | Finance ledger |
| DQ-REC-004 | Asset and liability totals must reconcile to mapped ledger lines | High | Finance ledger |
| DQ-REC-005 | Cash flow totals must reconcile to mapped cash-related ledger lines | Medium | Finance ledger |
| DQ-REC-006 | Claims expense note must reconcile to payments and liability movements | High | Payments, valuation, finance ledger |

## Actuarial-Support Reconciliation Checks

| Rule ID | Rule | Severity | Applies to |
| --- | --- | --- | --- |
| DQ-ACT-001 | Valuation extract must include valuation date | High | Claim liability valuation |
| DQ-ACT-002 | Valuation extract must include accident year or claim cohort | High | Claim liability valuation |
| DQ-ACT-003 | Valuation extract must include liability component | High | Claim liability valuation |
| DQ-ACT-004 | Paid claims in valuation extract should reconcile to payment transactions by accident year | High | Claim payments, valuation |
| DQ-ACT-005 | Outstanding claims liability totals must reconcile to financial statement liability lines | High | Valuation, finance ledger |
| DQ-ACT-006 | Liability movement must reconcile between opening and closing liability balances | High | Valuation |
| DQ-ACT-007 | Actuarial-support outputs must include caveats that they are not certified actuarial valuation | Medium | Financial pack |

## Privacy and FOI-Style Checks

| Rule ID | Rule | Severity | Applies to |
| --- | --- | --- | --- |
| DQ-PRI-001 | Direct worker identifiers must be excluded from curated reporting views | High | Curated views |
| DQ-PRI-002 | Power BI pages must not show worker names or direct employee identifiers | High | Power BI |
| DQ-PRI-003 | FOI-style extracts must remove direct identifiers | High | FOI-style extract |
| DQ-PRI-004 | FOI-style extracts must apply small-count suppression | High | FOI-style extract |
| DQ-PRI-005 | Psychological injury and serious injury data should be aggregated or suppressed where needed | High | FOI-style extract, Power BI |
| DQ-PRI-006 | External reporting outputs must document filters, assumptions, and exclusions | Medium | FOI-style extract |

## Reporting Obligation Checks

| Rule ID | Rule | Severity | Applies to |
| --- | --- | --- | --- |
| DQ-OBL-001 | Reporting obligation must have an owner | High | Reporting obligations |
| DQ-OBL-002 | Reporting obligation must have a due date | High | Reporting obligations |
| DQ-OBL-003 | Reporting obligation must have a status | High | Reporting obligations |
| DQ-OBL-004 | Overdue reporting obligations must be flagged | Medium | Reporting obligations |
| DQ-OBL-005 | FOI-style requests must have disclosure review status | High | Reporting requests |
| DQ-OBL-006 | Completed requests should have completion date populated | Medium | Reporting requests |
| DQ-OBL-007 | Submitted obligations requiring approval should have approved status | High | Reporting obligations |

## Controlled Hard Defects In Synthetic Extracts

The synthetic data generator deliberately seeds a small number of hard quality defects into the raw Excel-style outputs. These defects are expected findings for the SQL quality checks.

| Seeded defect | Expected SQL rule area |
| --- | --- |
| Missing `workplace_source_code` in selected incident rows | `DQ-CMP-007`, `DQ-MAP-002` |
| `incident_reported_date` before `incident_date` | Date validity checks |
| Legacy incident injury type code | `DQ-MAP-003` |
| Closed claim missing `claim_closed_date` | Claim lifecycle completeness |
| `claim_accepted_date` before `claim_lodgement_date` | `DQ-DAT-002` |
| Legacy claim type code | Claim type mapping |
| Duplicate `source_payment_id` rows | `DQ-DUP-003` |
| Legacy payment category code | `DQ-MAP-005` |
| `payment_date` before claim lodgement date | `DQ-DAT-004` |
| Legacy finance ledger account code | `DQ-MAP-006` |
| FOI-style request without disclosure review | `DQ-OBL-005`, privacy checks |
| Submitted obligation still under review | `DQ-OBL-007` |

These defects should not be manually corrected in the raw layer. The SQL workflow should load them, flag them, and either exclude, map, suppress, or explain them in curated reporting outputs.

## Data Quality Result Output

Each SQL check should produce a result that can be stored in `dq_results`.

Suggested fields:

| Field | Purpose |
| --- | --- |
| `dq_check_id` | Unique check identifier |
| `check_name` | Short name of the check |
| `rule_category` | Source, completeness, validity, mapping, reconciliation, privacy, or obligation |
| `severity` | High, medium, or low |
| `source_extract` | Extract or table checked |
| `failed_record_count` | Number of failed records |
| `check_run_date` | Date the check was run |
| `resolution_status` | Open, under review, resolved, accepted risk |

## Reporting Use

Data quality results support:

- SQL exception reporting;
- Power BI Data Quality and Reporting Obligations page;
- Excel financial pack caveats;
- FOI-style disclosure review;
- stakeholder recommendations.
