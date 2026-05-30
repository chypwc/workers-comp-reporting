# Performance Indicator Methodology

## Purpose

This document records the methodology used for statement-of-performance indicators in the SQL curated view, Excel financial and performance pack, and Power BI report.

The indicators are calculated from synthetic portfolio data and are intended to demonstrate repeatable reporting logic. They are not official published performance measures.

## Controlled Methodology Mapping

Indicator metadata is stored in:

```text
map.performance_indicator_method_map
```

The reporting view is:

```text
dbo.vw_statement_of_performance
```

The view is created by:

```text
sql/07_marts/04_performance_views.sql
```

The mapping table defines indicator code, name, group, numerator, denominator, calculation method, target direction, reporting unit, and display order.

## Indicator Methods

| Indicator code | Indicator | Group | Numerator | Denominator | Method | Unit | Direction |
| --- | --- | --- | --- | --- | --- | --- | --- |
| `PI_SERIOUS_INJURY_RATE` | Serious injury incidence rate | Work Health and Safety | Serious incidents | FTE | Serious incidents divided by FTE, multiplied by 1,000 | Rate per 1,000 FTE | Lower is better |
| `PI_RTW_RATE` | Return-to-work rate | Return to Work | RTW achieved cases | Cases requiring RTW tracking | Achieved cases divided by required cases | Percentage | Higher is better |
| `PI_AVG_DAYS_LOST` | Average days lost | Return to Work | Total days lost for lost-time claims | Lost-time claim count | Days lost divided by lost-time claims | Days | Lower is better |
| `PI_CLAIMS_CONFORMANCE` | Claims management conformance rating | Assurance | Average claims conformance score | Target claims conformance score | Actual score compared with target score | Score | Higher is better |
| `PI_REHAB_CONFORMANCE` | Rehabilitation management conformance rating | Assurance | Average rehabilitation score | Target rehabilitation score | Actual score compared with target score | Score | Higher is better |
| `PI_ASSET_LIABILITY_RATIO` | Asset-to-liability ratio | Financial Sustainability | Financial assets | Outstanding claims liability | Assets divided by liability | Ratio | Higher is better |
| `PI_OBLIGATIONS_ON_TIME` | Reporting obligations completed by due date | Reporting Obligations | Submitted-on-time obligations | Obligations due in reporting period | On-time submitted obligations divided by due obligations | Percentage | Higher is better |

## SQL Source Logic

| Indicator area | SQL source |
| --- | --- |
| Serious injury incidence rate | `int.incidents` and `int.hr_fte_reference` |
| Return-to-work rate | `int.injury_management_cases` |
| Average days lost | `int.claims` |
| Conformance ratings | `int.conformance_assessments` |
| Asset-to-liability ratio | `dbo.vw_financial_assets_liabilities` |
| Obligations completed by due date | `int.reporting_obligations` |

## Target And Status Logic

The curated view assigns `performance_status` using the following rules:

| Condition | Status |
| --- | --- |
| Actual value is missing | `Review` |
| No target is set | `Reported` |
| Higher-is-better indicator meets or exceeds target | `Meets target` |
| Lower-is-better indicator is less than or equal to target | `Meets target` |
| Target exists and is not met | `Below target` |

The view also sets `denominator_review_required_flag = 1` where the denominator is missing or zero.

## Validated 2025-06 Results

| Indicator | Result | Target | Status |
| --- | --- | --- | --- |
| Claims management conformance rating | 79.1667 | 85.0000 | Below target |
| Rehabilitation management conformance rating | 74.6875 | 85.0000 | Below target |
| Asset-to-liability ratio | 0.0193 | No target | Reported |
| Reporting obligations completed by due date | 0.6667 | No target | Reported |
| Average days lost | 28.9845 | No target | Reported |
| Return-to-work rate | 0.2086 | No target | Reported |
| Serious injury incidence rate | 201.5810 | No target | Reported |

Validation summary:

| Measure | Result |
| --- | --- |
| Indicator count | 7 |
| Below target count | 2 |
| Reported count | 5 |
| Denominator review count | 0 |

## Interpretation Notes

- `PI_SERIOUS_INJURY_RATE` is high because it is calculated as serious incidents per 1,000 FTE. The validated numerator is 510 serious incidents and the denominator is 2,530 FTE, giving `510 / 2530 * 1000 = 201.5810`.
- `PI_RTW_RATE` uses claims requiring return-to-work tracking as the denominator, not all claims.
- `PI_OBLIGATIONS_ON_TIME` uses obligations due by the reporting cut-off as the denominator, not every obligation in the register.
- Conformance indicators are the only indicators in the current set with explicit targets.

## Caveats

- These indicators are calculated from synthetic data for portfolio demonstration.
- The methodology is stable and documented, but formal adoption would require business owner approval.
- Performance outputs are reporting indicators, not actuarial estimates or operational decisions.
- Indicators with no target are reported but not classified as meeting or missing target.
