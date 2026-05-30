# Actuarial Support Process

## Purpose

This document explains the actuarial-support concepts used in the project.

The project is not a certified actuarial valuation project. It is a data and analytics project that demonstrates how claims, payments, finance, and valuation extracts can support financial reporting and actuarial-adjacent analysis.

## Actuarial Boundary

This project can demonstrate:

- preparing clean valuation input data;
- grouping claims into cohorts;
- summarising paid and incurred claims;
- reconciling claims data to finance and valuation extracts;
- explaining movements in outstanding claims liabilities;
- documenting caveats and uncertainty.

This project does not:

- calculate certified actuarial reserves;
- provide professional actuarial advice;
- endorse actuarial assumptions;
- replace an actuary's valuation process.

## Key Terms

| Term | Meaning |
| --- | --- |
| Paid claims | Payments already made on claims |
| Case estimate | Estimate assigned to known open claims |
| Incurred claims | Paid claims plus estimated outstanding claim costs |
| Outstanding claims liability | Estimated future cost of claims that have already occurred |
| Recovery | Amount recovered or expected to be recovered from another party |
| Accident year | Year in which the incident or injury occurred |
| Payment year | Year in which a payment was made |
| Financial year | Accounting/reporting year used for financial reporting |
| Valuation date | Date at which claim liabilities are estimated |
| Claim cohort | Group of claims used for analysis, such as accident year and injury type |
| Claims development | How claim costs change over time as claims mature |
| Claims triangle | Table showing claim costs by accident year and development period |
| Discounting | Adjustment to reflect the present value of future payments |
| Inflation assumption | Assumption about future claim cost increases |

## How Actuarial Support Fits The Workflow

```text
Claim records
        |
        v
Payment transactions
        |
        v
Claim cohorts by accident year / injury type / claim status
        |
        v
Actuarial-support valuation extract
        |
        v
Reconciliation to finance ledger and financial statement lines
        |
        v
Outstanding claims liability note and management commentary
```

## Claim Cohorts

Claims are grouped into cohorts so patterns can be analysed consistently.

Possible cohort dimensions:

- accident year;
- payment year;
- injury type;
- psychological or physical injury flag;
- claim status;
- lost-time flag;
- agency or business unit;
- payment category.

For this project, the main actuarial-support cohort should be:

```text
Accident year + claim type + injury type
```

This keeps the analysis useful without becoming overly complex.

## Paid, Case Estimate, Incurred, and Outstanding

The project should distinguish between:

| Measure | Plain-English meaning |
| --- | --- |
| Paid claims | Money already paid |
| Case estimate | Expected future cost for known claims |
| Incurred claims | Paid claims plus estimated future claim costs |
| Outstanding liability | Estimated future claim cost still unpaid |

Simple relationship:

```text
Incurred claims = paid claims + outstanding claims liability
```

This is a simplified project assumption. Real actuarial valuation may use more complex assumptions and methods.

## Simplified Claims Triangle

A simplified paid claims triangle can show how payments develop over time.

Example structure:

| Accident year | Development year 0 | Development year 1 | Development year 2 |
| --- | ---: | ---: | ---: |
| 2023 | 100 | 180 | 220 |
| 2024 | 120 | 210 |  |
| 2025 | 140 |  |  |

This shows that older accident years have had more time for claims to develop.

In this project, triangles are optional learning outputs. They should support understanding and commentary, not become the main project deliverable.

## Valuation Extract

The synthetic valuation extract should include fields such as:

| Field | Purpose |
| --- | --- |
| `valuation_date` | Date of the valuation extract |
| `financial_year` | Financial year supported by the valuation |
| `accident_year` | Year in which claims occurred |
| `claim_cohort` | Claim grouping used for valuation support |
| `liability_component` | Component such as case estimate, IBNR-style estimate, or recoveries |
| `paid_claims_amount` | Paid claims amount for the cohort |
| `outstanding_liability_amount` | Estimated unpaid liability for the cohort |

## Reconciliation Checks

The project should include actuarial-support reconciliation checks:

- paid claims in the valuation extract reconcile to claim payment transactions by accident year;
- outstanding claims liability totals reconcile to mapped financial statement lines;
- liability movements are explained between opening and closing balances;
- recoveries are treated consistently;
- valuation date and financial year are clearly documented.

## Financial Reporting Link

Outstanding claims liabilities can affect:

- statement of income and expenses;
- statement of assets and liabilities;
- claims expense note;
- outstanding claims liability note;
- asset-to-liability ratio;
- management commentary.

In the Excel financial pack, actuarial-support outputs should appear as:

- an outstanding claims liability note;
- an actuarial-support reconciliation table;
- caveats about valuation uncertainty;
- commentary explaining liability movement.

## Caveats

Use language like:

```text
This section uses synthetic valuation input data to demonstrate how claims liability information can support financial reporting reconciliation. It does not represent a certified actuarial valuation.
```

Avoid language like:

```text
This project calculates actuarial reserves.
```

## Learning Checklist

- [ ] Understand paid claims.
- [ ] Understand case estimates.
- [ ] Understand incurred claims.
- [ ] Understand outstanding claims liabilities.
- [ ] Understand recoveries.
- [ ] Understand accident year versus payment year.
- [ ] Understand valuation date.
- [ ] Understand claim cohorts.
- [ ] Understand simplified claims development.
- [ ] Understand how valuation outputs support financial reporting.
- [ ] Understand why actuarial estimates include uncertainty.
- [ ] Understand how to write careful caveats.
