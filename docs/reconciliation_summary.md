# Reconciliation Summary

## Purpose

This document summarises SQL reconciliation checks used to validate whether conformed claims, finance, valuation, budget, and performance datasets are suitable for reporting.

The reconciliations are based on synthetic data but follow production-style controls: source totals are compared to mapped reporting totals, differences are explained, and material variances are flagged for review.

## Payment To Ledger Reconciliation

### Purpose

This reconciliation compares claim payment records to general ledger financial records.

It supports financial reporting confidence by checking whether operational claim payments agree to finance ledger amounts for:

- claims expense;
- claims related recoveries;
- net GST receivable.

### Result

The payment-to-ledger reconciliation passed.

| Check | Source Amount | Target Amount | Variance | Tolerance | Status |
| --- | ---: | ---: | ---: | ---: | --- |
| Deduplicated claim payment gross amount to ledger claims expense including suspense | 25,729,825.85 | 25,729,824.31 | 1.54 | 2.00 | Pass |
| Deduplicated claim payment recoveries to ledger claims related recoveries | 238,447.21 | 238,447.21 | 0.00 | 2.00 | Pass |
| Deduplicated claim payment GST to ledger net GST receivable | 1,079,792.91 | 1,079,792.91 | 0.00 | 2.00 | Pass |

### Interpretation

The initial reconciliation showed differences because the raw payment extract included controlled duplicate payment rows. The corrected reconciliation deduplicates payments by `source_payment_id` before comparing to ledger totals.

The gross claims expense check also includes the legacy suspense claims account. This reflects a realistic finance review process where suspense or unmapped amounts are not ignored, but are separately identified and explained.

After these controls, the remaining gross variance is `$1.54`, which is below the `$2.00` tolerance and is treated as immaterial rounding or import precision variance.

### Reporting Caveat

The legacy suspense amount should remain visible in reporting caveats until it is reviewed and formally mapped or cleared. Duplicate payment rows should remain flagged in data quality reporting and excluded from financial reconciliation totals.

## Budget To Actual Reconciliation

### Purpose

This reconciliation compares mapped budget amounts to mapped general ledger actuals by financial statement line.

It supports annual-report-style financial monitoring by identifying material budget variances and statement lines that require explanation before being used in Excel reporting packs or Power BI financial pages.

### Result

The budget-to-actual reconciliation produced five passing lines and two review lines.

| Statement Line | Budget Amount | Actual Amount | Variance | Status |
| --- | ---: | ---: | ---: | --- |
| Net GST Receivable | 1,069,172.60 | 1,079,792.91 | 10,620.31 | Pass |
| Actuarial and Professional Services | 2,143,153.50 | 2,095,287.34 | -47,866.16 | Pass |
| Claims Administration Expense | 2,156,180.00 | 2,169,409.59 | 13,229.59 | Pass |
| Claims Expense | 3,754,409.00 | 25,728,316.41 | 21,973,907.41 | Review |
| Injury Management Expense | 2,126,520.90 | 2,120,141.61 | -6,379.29 | Pass |
| Claims Related Recoveries | 246,017.16 | 238,447.21 | -7,569.95 | Pass |
| Legacy Suspense Claims Account | 0.00 | 1,507.90 | 1,507.90 | Review |

### Interpretation

The claims expense variance is material and should be explained before final reporting. In this synthetic scenario, this may reflect budget phasing, extract timing, or a deliberate mismatch between the budget extract and high-volume claim payments.

The legacy suspense claims account is also flagged because there is actual expenditure but no budget line. This is a realistic finance review item rather than a reporting-ready statement line.

## Valuation Reconciliation

### Purpose

This reconciliation checks the actuarial-support valuation extract against payment and liability logic.

It is not a certified actuarial valuation. It is a data preparation and reconciliation process to support financial reporting and actuarial review.

### Result

All valuation reconciliation checks passed within the `$2.00` rounding tolerance.

| Check | Source Amount | Target Amount | Variance | Status |
| --- | ---: | ---: | ---: | --- |
| Paid claims to valuation paid claims amount | 25,491,378.64 | 25,491,379.35 | -0.71 | Pass |
| Opening net outstanding liability internal check | 18,022,600.22 | 18,022,599.76 | 0.46 | Pass |
| Closing net outstanding liability internal check | 55,989,821.82 | 55,989,822.09 | -0.27 | Pass |
| Movement in net outstanding liability internal check | 37,967,222.33 | 37,967,221.96 | 0.37 | Pass |

### Interpretation

The valuation extract is internally consistent for reporting support. Paid claims reconcile to the payment-derived claim cost amount, and opening, closing, and movement in net outstanding liability reconcile within rounding tolerance.

The valuation outputs should be labelled as actuarial-support data reconciliation only.

## Performance Indicator Reconciliation

### Purpose

This reconciliation validates whether the inputs for selected performance indicators are populated and logically usable.

The checks focus on numerator and denominator validity rather than financial equality.

### Result

All performance indicator input checks passed.

| Check | Source Amount | Target Amount | Status |
| --- | ---: | ---: | --- |
| Serious injury numerator cannot exceed incident denominator | 510 | 6,000 | Pass |
| Serious injury FTE denominator must be populated | 2,530 | 1 | Pass |
| Return-to-work achieved count cannot exceed RTW plan denominator | 253 | 1,213 | Pass |
| Average days lost inputs must have lost-time claims and non-negative days lost | 1,290 | 37,390 | Pass |
| Claims management conformance inputs must be populated | 18 | 1 | Pass |
| Rehabilitation management conformance inputs must be populated | 16 | 1 | Pass |
| Obligations submitted on time cannot exceed obligations due | 18 | 27 | Pass |

### Interpretation

The performance indicator inputs are suitable for curated reporting. The checks confirm that denominators exist, numerator counts do not exceed denominators, and conformance score inputs are present.

## Claims Trend And Liability Insight

### Purpose

The claims trend and liability insight analysis interprets claim volume, paid costs, high-cost claim concentration, and outstanding liability movement.

This analysis supports evidence-based stakeholder advice and prepares logic that can later be turned into curated SQL marts or Power BI measures.

### Key Findings

| Insight | Result |
| --- | --- |
| Psychological injury concentration | Psychological injury represents 20.5% of claims but 35.4% of paid claim cost. |
| High-cost claim concentration | High-cost claims represent 10.0% of claims but 42.5% of paid claim cost. |
| Psychological injury high-cost share | Psychological injury accounts for 61.0% of high-cost claims. |
| Outstanding liability position | Closing net outstanding liability is $55,989,822, with movement in net outstanding liability of $37,967,222. |

### Supporting Metrics

| Area | Claim Count | Lost-Time Claims | Total Days Lost | Total Claim Cost | Average Claim Cost | High-Cost Claims |
| --- | ---: | ---: | ---: | ---: | ---: | ---: |
| All claims | 2,000 | 1,290 | 37,390 | 25,491,378.64 | 12,745.69 | 200 |
| Psychological injury | 409 | 342 | 10,910 | 9,024,570.37 | 22,064.96 | 122 |
| High-cost claims at P90 threshold | 200 | 196 | 8,550 | 10,836,801.51 | 54,184.01 | 200 |

### Interpretation

Psychological injury is the clearest cost and duration driver in the synthetic portfolio. Although sprain and strain claims have the highest claim count, psychological injury claims have higher average cost, higher days lost, and a much higher share of high-cost claims.

High-cost claims are defined using the 90th percentile claim cost threshold of `$27,720.12`. This threshold is suitable for the optional high-cost claim risk flag and later ML extension.

## Output Locations

| Output Type | Local Location | SharePoint Location |
| --- | --- | --- |
| Reconciliation outputs | `data/reconciliation_outputs/` | `02_Load_Logs/reconciliation/` |
| Claims trend and liability insight outputs | `data/analysis_outputs/` | `02_Load_Logs/analysis/` |

## Reporting Caveats

- The data is synthetic and is designed to simulate realistic government-style source extracts.
- Reconciliation outputs support portfolio demonstration and reporting design; they are not official financial statements.
- Valuation outputs are actuarial-support reconciliations only and should not be described as certified actuarial estimates.
- Payment duplicate rows and legacy suspense account rows are deliberately retained as controlled data quality and finance review examples.
- Psychological injury and small-count outputs should be handled carefully in external or FOI-style reporting.
