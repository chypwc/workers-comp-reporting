# Synthetic Data Generation Design

## Purpose

This document defines how the synthetic raw Excel extracts should be generated consistently across source systems.

The project should not generate each Excel file independently. Instead, it should generate a small synthetic operating environment first, then export source-like Excel extracts from that shared environment.

## Generation Order

Generate source data in this order:

1. Reference data:
   - agencies;
   - business units;
   - workplaces;
   - workers;
   - HR/FTE.
2. Incident data:
   - incidents linked to workers, agencies, and workplaces.
3. Claim data:
   - claims linked to workers and usually linked to incidents.
4. Claim status history:
   - status movement rows linked to claims.
5. Injury management data:
   - cases linked to workers, incidents, and claims where available.
6. Payment data:
   - payment transactions linked to claims.
7. Claim liability valuation data:
   - outstanding liability grouped by accident year, claim cohort, and liability component.
8. Finance ledger data:
   - ledger lines derived partly from payment totals, valuation movements, investment income, receivables, payables, assets, and equity.
9. Budget data:
   - budget values generated from plausible financial expectations, not copied exactly from actuals.
10. Conformance and reporting registers:
   - conformance assessment results;
   - reporting requests;
   - reporting obligations.

## Shared Identifier Logic

Later extracts should reuse identifiers generated in earlier extracts.

Example:

```text
worker_reference.xlsx
  source_worker_id = W000123

incident_extract_2025_06.xlsx
  source_worker_id = W000123
  source_incident_id = I000456

claims_extract_2025_06.xlsx
  source_worker_id = W000123
  source_incident_id = I000456
  source_claim_id = C000789

claim_payments_2025_06.xlsx
  source_claim_id = C000789
```

This allows SQL to join the raw extracts in a realistic way.

## Core Consistency Rules

The synthetic generator should follow these rules:

- every claim has a valid worker;
- most claims have a valid incident;
- some incidents do not become claims;
- every payment links to a valid claim unless intentionally created as a data quality exception;
- closed claims have a close date;
- open claims usually have a blank close date;
- accepted claims have an accepted date;
- lost-time claims usually have `days_lost_to_date` greater than zero;
- no-lost-time claims usually have `days_lost_to_date` equal to zero;
- payment dates should usually be on or after claim lodgement dates;
- posting dates can be later than payment dates;
- claim status history should not overlap for the same claim;
- the latest status history row should match the current claim status in the claims extract;
- worker records should include agency, business unit, and primary workplace identifiers;
- HR/FTE records should exist for agency, business unit, and workplace combinations used in worker, incident, and claim records;
- finance ledger claim payment totals should broadly reconcile to claim payment extract totals;
- outstanding liability movement should reconcile to financial reporting lines;
- valuation closing liability should reconcile to the outstanding claims liability ledger or reporting line.

## Controlled Data Quality Issues

The data should include a small amount of controlled messiness so that data quality checks have something realistic to find.

Suggested issues:

- a small number of missing workplace codes;
- inconsistent raw agency or workplace names;
- late-reported incidents;
- amended source records;
- late-arriving records;
- backdated transactions;
- a small number of claims without matching incident records;
- reversed or cancelled payment transactions;
- adjusted payment transactions;
- missing optional dates;
- mapping gaps for selected codes;
- records crossing financial years;
- small reconciliation differences that require explanation.

The data should not be so messy that the project becomes hard to complete. Most records should remain internally consistent.

## Record Count Guidance

Recommended portfolio scale with enough claim-level observations for the optional high-cost claim risk flag demonstration:

| Extract | Suggested records |
| --- | --- |
| Workers | 3,000 |
| Agencies and workplaces | 50-100 |
| HR/FTE rows | 150-300 |
| Incidents | 6,000 |
| Claims | 2,000 |
| Claim status history | 5,000-7,000 |
| Injury management cases | 1,200-1,500 |
| Claim payments | 18,000-22,000 |
| Valuation rows | 150-250 |
| Finance ledger rows | 2,500-3,500 |
| Budget rows | 250-400 |
| Conformance rows | 20-80 |
| Reporting requests | 50-120 |
| Reporting obligations | 30-80 |

These counts are large enough to demonstrate retrieval, analysis, and reporting on sizeable datasets, while remaining manageable in Excel, SQL Server, Python, and Power BI.

The optional high-cost claim risk flag is trained at claim level. With around 2,000 claims, a top 10% high-cost definition gives around 200 high-cost claims. This is sufficient for a portfolio ML demonstration using logistic regression, decision tree, random forest, or gradient boosting as optional comparison methods.

This is not enough to claim a production-quality predictive model. A real production model would require more historical periods, stronger validation, governance review, bias assessment, privacy assessment, and business approval.

## Modelling Boundary

The optional high-cost claim risk flag should be generated later from historical synthetic claim and payment data, not assigned directly as a raw source field.

The main raw extracts should support the optional modelling extension, but the core project does not depend on machine learning.

## Related Field Dictionary

Use `docs/raw_excel_extract_field_dictionary.md` as the source of truth for raw Excel extract field names, definitions, field types, and synthetic generation notes.

Use `docs/synthetic_data_script_framework.md` as the source of truth for the modular Python generation framework.
