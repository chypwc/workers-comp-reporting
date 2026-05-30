# Financial Statement Mapping

## Purpose

This document explains how synthetic finance, claims payment, budget, investment income, and liability valuation data are mapped into annual-report-style financial outputs.

The mapping is designed to support a portfolio demonstration of financial reporting logic. It is not an official statutory chart of accounts, certified actuarial valuation, or production ACT Government mapping.

## Mapping Layer

Financial statement line mapping is controlled in:

```text
map.financial_statement_line_map
```

The mapping table is seeded by:

```text
sql/03_mapping/02_insert_mapping_seed_data.sql
```

It maps source domains and account codes to:

| Field | Purpose |
| --- | --- |
| `statement_name` | Statement family, such as Income and Expenses or Assets and Liabilities. |
| `statement_section` | Statement section, such as Income, Expenses, Current Receivables, or Liabilities. |
| `statement_line` | Reportable statement line. |
| `normal_balance` | Debit or credit orientation for interpretation. |
| `display_order` | Stable presentation order for Excel and reporting views. |

## Source Domains

| Source domain | Use |
| --- | --- |
| `general_ledger_account` | Ledger-based income, expenses, receivables, and review lines. |
| `investment_income_account` | Investment income account codes mapped into the same financial statement structure. |

Budget and valuation data do not create separate statement-line taxonomies. They are reconciled or presented through the same reporting lines where relevant.

## Financial Statement Line Mapping

| Source domain | Source code | Source description | Statement | Section | Statement line | Display order |
| --- | --- | --- | --- | --- | --- | --- |
| `general_ledger_account` | `110300` | Net GST Receivable | Assets and Liabilities | Current Receivables | Net GST Receivable | 110 |
| `investment_income_account` | `430100` | Bank Interest Income | Income and Expenses | Income | Investment Income | 205 |
| `investment_income_account` | `430200` | Investment Interest Income | Income and Expenses | Income | Investment Income | 205 |
| `investment_income_account` | `430300` | Distribution Income | Income and Expenses | Income | Investment Income | 205 |
| `general_ledger_account` | `420200` | Claims Related Recoveries | Income and Expenses | Income | Claims Related Recoveries | 210 |
| `general_ledger_account` | `500100` | Claims Expense | Income and Expenses | Expenses | Claims Expense | 310 |
| `general_ledger_account` | `510100` | Claims Administration Expense | Income and Expenses | Expenses | Claims Administration Expense | 320 |
| `general_ledger_account` | `510200` | Injury Management Expense | Income and Expenses | Expenses | Injury Management Expense | 330 |
| `general_ledger_account` | `510300` | Actuarial and Professional Services | Income and Expenses | Expenses | Actuarial and Professional Services | 340 |
| `general_ledger_account` | `599999` | Legacy suspense claims account | Income and Expenses | Unmapped or Review | Legacy Suspense Claims Account | 990 |

The legacy suspense account is intentionally mapped to `Unmapped or Review` so it remains visible in the Excel pack, budget variance output, and control summaries.

## Curated Financial Views

| View | Purpose |
| --- | --- |
| `dbo.vw_financial_income_expenses` | Income, expense, and review lines for the Excel pack. |
| `dbo.vw_financial_assets_liabilities` | Net GST receivable and outstanding claims liability statement lines. |
| `dbo.vw_financial_cash_flows` | Cash inflows, cash outflows, and other cash movements. |
| `dbo.vw_financial_budget_variance` | Budget-to-actual comparison by mapped statement line. |
| `dbo.vw_claims_expense_note` | Claims expense note by mapped payment category. |
| `dbo.vw_outstanding_claims_liability_note` | Outstanding claims liability support note by valuation component. |
| `dbo.vw_actuarial_valuation_reconciliation` | Actuarial-support reconciliation checks for valuation inputs. |

## Current Reporting Outputs

For reporting period `2025-06`, the Excel financial pack presents:

| Output | Key result |
| --- | --- |
| Income and expenses | Claims Expense is the largest expense line at `$25.728m`; Legacy Suspense Claims Account is flagged for review. |
| Assets and liabilities | Net GST Receivable is `$1.080m`; Outstanding Claims Liability is `$55.990m`. |
| Cash flows | Claims Expense is presented as a cash outflow; Legacy Suspense Claims Account remains a review movement. |
| Budget variance | Claims Expense has the major variance, `$21.974m` actual above budget. |
| Claims expense note | Total claims expense note agrees to the claims financial summary at `$25.491m`. |
| Outstanding liability note | Closing liability agrees to the Assets and Liabilities view at `$55.990m`. |

Values in the Excel pack are presented in `$'000` where appropriate.

## Reconciliation Controls

| Control | Result |
| --- | --- |
| Payment to ledger reconciliation | Gross payments, recoveries, and GST reconcile within tolerance after excluding duplicate extra payment rows. |
| Budget-to-actual reconciliation | Five checks pass and two require review, driven by Claims Expense and Legacy Suspense Claims Account. |
| Valuation reconciliation | Paid claims, opening liability, closing liability, and movement checks pass within the rounding tolerance. |
| Claims expense note | Duplicate-excluded payment rows and legacy category review lines remain visible. |

## Caveats

- The financial statement mapping supports annual-report-style presentation only.
- It is not a statutory reporting chart of accounts.
- Outstanding claims liability outputs are actuarial-support extracts, not certified actuarial valuations.
- Review lines are deliberately retained so unresolved synthetic quality and mapping scenarios remain visible.
- Formal publication would require finance owner review, actuarial review where relevant, and approval of financial statement classifications.
