# Synthetic Data Quality Issue Design

## Purpose

This document defines the controlled data quality issues that should be seeded into the synthetic raw Excel extracts.

The goal is to make the project realistic without making the data too messy to use. Most records should remain consistent. A small number of records should contain issues that a Data and Analytics Officer would need to detect, explain, or resolve before reporting.

## Design Principle

Synthetic data quality issues should be:

- intentional;
- limited in volume;
- traceable to specific extracts;
- detectable through SQL checks;
- relevant to reporting, privacy, reconciliation, or stakeholder advice.

They should not break the whole dataset.

## Recommended Issue Rates

| Issue type | Suggested rate |
| --- | --- |
| Missing optional fields | 5-10% |
| Missing important reporting fields | 1-3% |
| Duplicate source records | 0.5-1% |
| Invalid date sequences | 0.5-1% |
| Unmapped source codes | 1-2% |
| Amended records | 1-3% of relevant operational records |
| Late-arriving records | 1-3% of relevant operational or payment records |
| Backdated transactions | 1-2% of payment or finance records |
| Reversed or adjusted payments | 2-5% of payment records |
| Claims without matching incidents | 3-8% of claims |
| Incidents that never become claims | 40-70% of incidents |
| Small reconciliation differences | 0-2% of relevant totals |

These rates are guidelines only. The final generator can use approximate counts.

## Issue Catalogue

| Issue | Extracts affected | Example | Why it matters | SQL check |
| --- | --- | --- | --- | --- |
| Missing workplace code | incidents, claims, injury management | `workplace_source_code` is blank | Prevents workplace-level reporting | Mandatory field / reference completeness check |
| Inconsistent agency names | agency/workplace reference | `CMTEDD Corp Services` vs standard reporting name | Requires mapping before reporting | Reference mapping check |
| Unknown injury type | incidents, claims | `Other/Unclear` or typo | Affects injury trend reporting | Injury code mapping check |
| Amended source record | incidents, claims, payments | same business record appears with later extract date and changed source value | Shows why versioning and load audit matter | Latest-record selection / amended record check |
| Late-arriving record | incidents, claims, payments | incident occurred in May but first appears in June extract | Changes prior-period reporting and trend interpretation | Incident or transaction period versus extract period check |
| Backdated transaction | payments, finance ledger | posting occurs in July but payment or transaction date belongs to June | Affects period cut-off and reconciliation | Posting date versus transaction date check |
| Incident reported before incident date | incidents | `incident_reported_date < incident_date` | Invalid date sequence | Incident date logic check |
| Claim accepted before lodgement | claims | `claim_accepted_date < claim_lodgement_date` | Invalid claim lifecycle | Claim date logic check |
| Closed claim without close date | claims | `claim_status_raw = Closed`, no `claim_closed_date` | Open/closed reporting error | Closed claim completeness check |
| Lost-time claim with zero days lost | claims | `lost_time_flag = true`, `days_lost_to_date = 0` | Inconsistent lost-time reporting | Lost-time consistency check |
| No-lost-time claim with high days lost | claims | `lost_time_flag = false`, `days_lost_to_date > 0` | Inconsistent claim classification | Lost-time consistency check |
| Claim without matching incident | claims | `source_incident_id` blank or not found | May be valid, but needs explanation | Claim-to-incident match check |
| Payment without valid claim | payments | `source_claim_id` not found in claims | Financial reconciliation risk | Payment-to-claim match check |
| Payment before claim lodgement | payments | `payment_date < claim_lodgement_date` | Invalid payment timeline | Payment date logic check |
| Reversed payment | payments | negative `payment_amount` or status `Reversed` | Must be handled in net cost reporting | Payment status and sign check |
| Cancelled payment included in totals | payments | `payment_status_raw = Cancelled` with non-zero amount | Can overstate paid claims | Exclusion/reconciliation check |
| Duplicate source payment | payments | same `source_payment_id` appears twice | Can overstate claim costs | Duplicate record check |
| Ledger account not mapped | finance ledger, budget | unknown `account_code` | Breaks financial statement mapping | Account mapping completeness check |
| Ledger/payment reconciliation difference | payments, finance ledger | payment total differs from ledger claim payment line | Requires explanation before reporting | Payment-to-ledger reconciliation check |
| Liability valuation total mismatch | valuation, finance ledger | valuation net liability differs from ledger liability line | Financial reporting risk | Valuation-to-ledger reconciliation check |
| Missing FTE for agency | HR/FTE, incidents, claims | claims exist for agency with no FTE row | Incidence rate denominator missing | FTE coverage check |
| Overdue reporting request | reporting requests | due date passed, no completed date | Workload and obligation monitoring | Request status check |
| FOI request without disclosure review | reporting requests | request type FOI-style, review flag false | Privacy/disclosure risk | Disclosure review check |
| Submitted obligation without approval | reporting obligations | submitted but approval status not approved | Governance issue | Approval-before-submission check |

## Issues To Avoid For The First Build

Do not include these in the first version unless the core workflow is already working:

- complex duplicate worker identity resolution;
- multi-employer claim transfers;
- detailed medical provider records;
- complex common law settlement pathways;
- partial claim liability reopenings across many years;
- multiple currencies;
- real personally identifying information.

These are realistic, but they are too complex for the first build.

## Documentation Rule

Every seeded issue type should be documented in:

- this file;
- `docs/data_quality_rules.md`;
- SQL data quality check outputs later in the project.

The final report should explain unresolved material issues in plain English.

## Current Implementation Status

The generator now applies a small controlled hard-defect layer to the raw Excel-style outputs.

Currently implemented scenarios include:

- incidents that do not become claims;
- broad or unclear injury type coding;
- reversed payment records;
- recovery amounts that reduce net claim cost;
- overdue reporting requests;
- overdue reporting obligations;
- conformance assessments below target.

Currently implemented hard defects include:

- missing workplace codes in a small number of incident rows;
- incident reported dates before incident dates;
- legacy injury type codes that require mapping;
- closed claims missing close dates;
- claim accepted dates before claim lodgement dates;
- legacy claim type codes that require mapping;
- duplicate payment source identifiers;
- legacy payment categories that require mapping;
- payment dates before claim lodgement dates;
- unmapped finance ledger account codes;
- FOI-style requests without disclosure review;
- submitted reporting obligations still marked as under review.

The dedicated module `scripts/generators/data_quality_issues.py` records the controlled issue catalogue and applies these changes after the base synthetic data is generated. This keeps the base data logic understandable while ensuring the final raw Excel extracts contain realistic quality findings for SQL checks.

After changing the hard-defect layer, regenerate the Excel extracts and re-upload the affected files to SharePoint so the SQL load uses the documented version of the raw data.

## Latest Generated Issue Counts

The following issue counts were produced when the generator was rerun after fixing weekly compensation generation and applying the hard-defect layer.

| Defect | Count |
| --- | ---: |
| Incidents missing workplace code | 12 |
| Incidents reported before incident date | 8 |
| Incidents with legacy injury type | 12 |
| Closed claims missing close date | 6 |
| Claims accepted before lodgement | 5 |
| Duplicate payment source IDs | 5 |
| Payments with legacy payment category | 10 |
| Ledger rows with unmapped account code | 4 |
| FOI-style requests without disclosure review | 3 |
| Submitted obligations still under review | 3 |

The generator prints normal consistency checks before the hard-defect layer is applied, then prints this controlled issue summary after the export dataframes have been altered. The SQL data quality layer should therefore detect the final hard-defect counts from the regenerated Excel extracts.

The latest generation also confirmed that weekly compensation payments are generated from lost-time claims only. The `DQ-CON-PAY-001` lifecycle check should therefore return zero failures after the regenerated CSV files are re-imported into SQL Server.
