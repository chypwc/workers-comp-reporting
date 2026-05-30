# Day 2: Actuarial and Financial Reporting Learning

## Purpose

This note captures the Day 2 learning blocks for the project.

The goal is to understand enough workers' compensation, actuarial-support, and financial reporting concepts to design realistic synthetic data and reporting outputs. This is not intended to replace professional actuarial or accounting advice.

## Block 1: Claims Cost Concepts

### Paid Claims

Paid claims are amounts already paid.

Example:

```text
Medical payment:        $2,000
Weekly compensation:    $8,000
Rehabilitation:         $1,500
Total paid claims:     $11,500
```

These are actual transactions and usually come from payment or finance systems.

### Case Estimate

A case estimate is the expected future cost for a known claim.

Example:

```text
Claim CLM-001
Paid so far:        $11,500
Case estimate:      $20,000
```

This means the claim has already cost `$11,500`, and the claims team expects another `$20,000` may be needed.

### Outstanding Claims Liability

Outstanding claims liability is the estimated unpaid future cost for claims that have already happened.

At a simple claim level:

```text
Outstanding liability = expected future payments
```

For one known claim, the outstanding liability may look the same as the case estimate. At a portfolio or fund level, outstanding liability is broader and may include case estimates, future development, unreported claims, claim handling expenses, recoveries, and actuarial adjustments.

### Incurred Claims

Incurred claims means the total expected cost of claims that have already happened.

Simplified formula:

```text
Incurred claims = paid claims + outstanding claims liability
```

Example:

```text
Paid claims:                  $11,500
Outstanding liability:        $20,000
Incurred claims:              $31,500
```

### Recoveries

Recoveries are amounts expected to be recovered from another party.

Example:

```text
Gross incurred claims:        $31,500
Expected recovery:             $3,000
Net incurred claims:          $28,500
```

Simple formula:

```text
Net incurred claims = gross incurred claims - recoveries
```

### Case Estimate vs Outstanding Liability

| Concept | Level | Meaning |
| --- | --- | --- |
| Case estimate | Individual known claim | Expected future cost for a specific known claim |
| Outstanding liability | Portfolio, fund, or reporting level | Total estimated unpaid future cost across claims |

Simplified relationship:

```text
Outstanding claims liability
= case estimates
+ additional actuarial allowances
- expected recoveries
+/- other adjustments
```

## Block 2: Time Concepts

### Accident Year

Accident year means the year the incident or injury happened.

Example:

```text
Incident date: 15 March 2023
Accident year: 2023
```

Claims are often grouped by accident year so that analysts can observe how claims from the same injury period develop over time.

### Payment Year

Payment year means the year a payment was made.

Example:

```text
Incident date: 15 March 2023
Payment date: 10 August 2025
Payment year: 2025
```

A claim can happen in one year and have payments in later years.

### Financial Year

Financial year means the accounting or reporting year.

In Australia, the financial year usually runs:

```text
1 July to 30 June
```

Example:

```text
Date: 10 August 2025
Financial year: 2025-26
```

Another example:

```text
Date: 15 March 2025
Financial year: 2024-25
```

Annual reports, budgets, finance ledgers, and performance indicators usually use financial year.

### Valuation Date

Valuation date means the date at which outstanding claims liabilities are estimated.

Example:

```text
Valuation date: 30 June 2025
```

This means:

```text
Based on information available at 30 June 2025, what future claim payments do we expect for claims that have already happened?
```

For an annual report, the valuation date usually aligns with the financial year end.

### Combined Example

One claim can involve all four concepts:

```text
Incident date:       15 March 2023
Accident year:       2023

Payment date:        10 August 2025
Payment year:        2025

Financial year:      2025-26
because 10 August 2025 is in FY2025-26

Valuation date:      30 June 2025
used to estimate unpaid future costs at year end
```

## Block 3: Claim Cohorts, Claims Development, and Claims Triangles

### Claim Cohort

A claim cohort is a group of claims that share common characteristics.

Examples:

```text
Accident year = 2023
```

or:

```text
Accident year = 2023
Injury type = Psychological injury
```

For this project, a manageable cohort is:

```text
Accident year + claim type + injury type
```

Example:

```text
2024 + Lost-time + Musculoskeletal injury
```

### Claims Development

Claims development means how claim costs change over time.

Example:

```text
At claim lodgement:      $2,000 expected cost
After 6 months:          $8,000 expected cost
After 12 months:        $18,000 expected cost
After 24 months:        $25,000 expected cost
```

Costs can develop because treatment continues, weekly compensation continues, return to work takes longer, legal costs arise, or estimates are revised.

### Development Period

A development period is how long after the accident year the claim cost is measured.

Example:

```text
Accident year: 2023
Development year 0: costs paid in 2023
Development year 1: costs paid in 2024
Development year 2: costs paid in 2025
```

If a claim happened in 2023 and was paid in 2025:

```text
Accident year = 2023
Payment year = 2025
Development year = 2
```

### Claims Triangle

A claims triangle is a table that shows claim costs by accident year and development period.

Example paid claims triangle:

| Accident year | Dev year 0 | Dev year 1 | Dev year 2 |
| --- | ---: | ---: | ---: |
| 2023 | 100,000 | 180,000 | 220,000 |
| 2024 | 120,000 | 210,000 |  |
| 2025 | 140,000 |  |  |

The shape is a triangle because newer accident years have fewer observed development periods.

### Paid vs Incurred Triangle

| Triangle type | Includes |
| --- | --- |
| Paid triangle | Actual payments only |
| Incurred triangle | Paid claims plus outstanding estimates |

For this project, simplified triangles may be used as learning and insight outputs. They should not become the main project deliverable.

## Block 4: How Actuarial-Support Data Connects To Financial Reporting

The key idea:

```text
Workers' compensation financial reports need to show both what has already been paid and what is still expected to be paid in the future.
```

### Payments vs Liabilities

Claim payments are amounts already paid.

Example:

```text
Payments made during 2024-25: $4.0m
```

Outstanding claims liability is the estimated future cost for claims that have already happened.

Example:

```text
Estimated unpaid future claims cost at 30 June 2025: $21.5m
```

Financial reporting needs both.

### Where Payments Appear

Claim payments can appear in:

- claims expense note;
- cash flow statement;
- finance ledger reconciliation;
- Power BI claims cost page.

### Where Outstanding Liability Appears

Outstanding claims liability appears on the statement of assets and liabilities.

It is a liability because the scheme expects future payments.

Example:

```text
Outstanding claims liability at 30 June 2025: $21.5m
```

This is not all this year's expense. It is the year-end liability balance.

### How Liability Movement Affects Expense

The financial report also needs to show how the liability changed during the year.

Example:

```text
Opening outstanding claims liability:       $18.0m
Closing outstanding claims liability:       $21.5m
Movement in outstanding liability:           $3.5m
```

The increase of `$3.5m` affects the current year expense.

Formula:

```text
Claims expense for year =
claim payments during year
+ increase in outstanding claims liability
- recoveries
```

Example:

```text
Claim payments during year:                  $4.0m
Increase in outstanding liability:            $3.5m
Recoveries:                                  $0.0m
--------------------------------------------------
Claims expense for year:                     $7.5m
```

### Why We Use Movement, Not Full Closing Liability

We do not add the full closing liability to this year's expense because part of that liability was already recognised in prior years.

```text
Opening liability: $18.0m
```

That amount already existed at the start of the year.

Only the change is new for the current year:

```text
Closing liability: $21.5m
Opening liability: $18.0m
Increase:           $3.5m
```

So the current year expense gets the movement, not the whole closing balance.

### How This Appears In The Project

The project will use source extracts such as:

```text
raw_claim_payments
raw_general_ledger
raw_claim_liability_valuation
```

SQL will produce reporting views such as:

```text
vw_claims_expense_note
vw_outstanding_claims_liability_note
vw_actuarial_valuation_reconciliation
vw_financial_income_expenses
vw_financial_assets_liabilities
```

These will feed the Excel financial pack.

### Financial Pack Logic

Claims expense note:

```text
Claim payments during year
+ movement in outstanding claims liability
- recoveries
= claims expense
```

Statement of income and expenses:

```text
Shows claims expense for the year.
```

Statement of assets and liabilities:

```text
Shows closing outstanding claims liability.
```

Actuarial-support reconciliation:

```text
Valuation extract total
reconciles to
financial statement liability line.
```

## Project Takeaway

The Data and Analytics Officer may not calculate actuarial reserves, but should understand:

- where valuation data comes from;
- how it connects to financial reporting;
- whether it reconciles to finance data;
- what caveats apply;
- how to explain movements to stakeholders.

This supports the job description's focus on financial reporting, data quality, reporting obligations, stakeholder advice, and evidence-based decision-making.

## Block 5: Short-Tail vs Long-Tail Claims

A short-tail claim is usually resolved and paid relatively quickly.

Example:

```text
Minor cut injury
Medical treatment only
Claim opened and closed within 2 months
Most costs known quickly
```

Short-tail claims are easier to estimate because there is less uncertainty about future payments.

A long-tail claim takes longer to resolve and may have payments over many months or years.

Example:

```text
Serious back injury
Weekly compensation for time off work
Ongoing treatment
Rehabilitation
Possible legal costs
Claim remains open for several years
```

Workers' compensation often has long-tail features because claims can involve ongoing weekly compensation, long recovery periods, repeated medical treatment, rehabilitation, psychological injury, legal disputes, permanent impairment, settlement, or common law costs.

| Claim type | Meaning | Estimation difficulty |
| --- | --- | --- |
| Short-tail | Costs known quickly | Lower uncertainty |
| Long-tail | Costs emerge over time | Higher uncertainty |

Long-tail claims are more relevant to outstanding claims liability because future payments remain uncertain.

## Block 6: Common Workers' Compensation Valuation Components

Workers' compensation claim costs can include several components.

### Weekly Compensation

Weekly compensation is income support paid to a worker while they cannot work, or cannot work their normal hours, because of a work-related injury.

Example:

```text
Worker is off work for 8 weeks
Weekly compensation payment: $1,200 per week
Total weekly compensation: $9,600
```

Weekly compensation can continue for many weeks or months and is often linked to lost-time claims.

### Medical and Treatment Costs

Medical and treatment costs include care and treatment such as:

- GP appointments;
- specialist appointments;
- surgery;
- physiotherapy;
- psychology treatment;
- medication;
- imaging such as MRI or X-ray.

These costs are common across many claims and can continue over time.

### Rehabilitation Costs

Rehabilitation costs support recovery and return to work.

Examples:

- workplace rehabilitation provider fees;
- functional assessments;
- return-to-work programs;
- workplace modifications;
- occupational therapy.

These costs are closely linked to return-to-work outcomes and injury management performance.

### Legal Costs

Legal costs may arise when claims involve disputes, reviews, appeals, settlements, or legal advice.

Examples:

- legal representation;
- tribunal or court-related costs;
- dispute resolution costs;
- independent legal advice.

Legal costs may indicate claim complexity and can appear later in the claim lifecycle.

### Common Law or Settlement Costs

Some claims may result in larger settlement-style payments, depending on the scheme and legal context.

Examples:

- negotiated settlement;
- common law damages;
- lump sum settlement;
- permanent impairment-related payment.

These costs can create high-cost claims and may need careful explanation in financial commentary.

### Claim Handling Expenses

Claim handling expenses are costs of managing claims, not payments directly to or for the worker.

Examples:

- insurer or claims manager fees;
- administration costs;
- assessment fees;
- case management costs;
- external claims handling services.

These costs may be reported separately from claim payments.

### Recoveries

Recoveries are amounts expected to be recovered from another party.

Examples:

- third-party recoveries;
- insurer recoveries;
- overpayment recovery;
- contribution from another responsible party.

Recoveries reduce net claim cost.

```text
Net claim cost = gross claim cost - recoveries
```

For this project, synthetic payment categories can include:

```text
Weekly Compensation
Medical and Treatment
Rehabilitation
Legal
Settlement
Claim Handling Expense
Recovery
Other
```

## Block 7: Discounting In Outstanding Claims Liability

Discounting is about the time value of money.

The simple idea:

```text
A dollar paid in the future is not valued exactly the same as a dollar paid today.
```

Outstanding claims liability estimates future payments. If the scheme expects to pay `$10,000` three years from now, the present value may be less than `$10,000`, because money held today can earn interest or investment income before the payment is made.

Simple example:

```text
Future claim payment in 1 year: $10,000
Discount rate: 5%
Present value: $10,000 / 1.05 = $9,524
```

The further into the future a payment is expected, the more discounting can affect its present value.

For this project, discounting should be kept simple:

- include a synthetic `discount_rate` field in the valuation extract if useful;
- include a `discounted_liability_amount` field if useful;
- explain that the amount is supplied by the valuation extract;
- use it for reconciliation and reporting demonstration only;
- do not claim to calculate actuarial discounted reserves.

Good wording:

```text
The valuation extract includes a synthetic discounted outstanding liability amount. This project uses that amount for reconciliation and reporting demonstration only.
```

## Block 8: Inflation Assumptions In Claims Cost Estimates

Inflation means costs may increase over time.

The simple idea:

```text
A treatment, service, or weekly payment may cost more in the future than it costs today.
```

Example:

```text
Expected medical treatment cost today: $10,000
Expected inflation: 4%
Expected cost next year: $10,400
```

Inflation can affect workers' compensation costs such as:

- wage growth;
- medical fee increases;
- rehabilitation provider costs;
- legal cost increases;
- settlement expectations;
- general economic conditions;
- scheme-specific claim cost trends.

Inflation and discounting work in opposite directions conceptually.

| Concept | Effect |
| --- | --- |
| Inflation | Increases expected future payments |
| Discounting | Converts future payments back to present value |

For this project, inflation should be kept simple:

- include a synthetic `inflation_assumption` field in the valuation extract if useful;
- include an `undiscounted_liability_amount`;
- include a `discounted_liability_amount`;
- explain that these are synthetic valuation inputs;
- use them for reporting and reconciliation only.

Good wording:

```text
The valuation extract includes synthetic inflation and discounting assumptions to demonstrate how valuation inputs may support financial reporting.
```

## Block 9: Why Actuarial Estimates Include Uncertainty

Actuarial estimates are not exact accounting transactions. They are estimates of future claim costs based on information available at a point in time.

A payment transaction is known:

```text
Payment date:       10 August 2025
Payment amount:     $2,000
Payment category:   Medical
```

An outstanding claims liability estimate is uncertain:

```text
Expected future claim cost: $25,000
```

That future cost has not happened yet and may change.

Outstanding liability can change because:

- the worker needs more treatment than expected;
- return to work takes longer;
- weekly compensation continues;
- a claim becomes disputed;
- legal costs arise;
- medical costs increase;
- new information becomes available;
- inflation assumptions change;
- discount rates change;
- claims are reported late;
- recovery expectations change.

Example:

```text
Outstanding liability estimate at 30 June 2025: $25,000
Updated estimate six months later:              $38,000
Reason: worker required surgery and return to work was delayed
```

The original estimate was not necessarily wrong based on information available at the time. It changed because new information emerged.

For this project:

- the valuation extract supplies synthetic outstanding liability estimates;
- SQL reconciles valuation totals to financial reporting lines;
- the Excel financial pack explains liability movement;
- commentary includes caveats;
- the project does not claim to calculate certified reserves.

Good wording:

```text
Outstanding claims liability is based on synthetic valuation input data and is subject to uncertainty. This project demonstrates data preparation, reconciliation, and reporting support rather than certified actuarial valuation.
```

Avoid wording:

```text
The outstanding liability is the exact future claim cost.
```
