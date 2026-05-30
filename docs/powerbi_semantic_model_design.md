# Power BI Semantic Model Design

## Purpose

The Power BI report imports curated SQL views through Dataflow Gen1. Those views are already aggregated, so the semantic model should be intentionally lightweight. It should add shared slicers, business-friendly dimensions, and DAX measures without pretending the model is a full claim-level star schema.

## Implemented Ingestion Pattern

```text
SQL Server / SSMS on EIGEN
        ↓
WorkersCompReporting curated SQL views
        ↓
On-premises data gateway: EIGEN-SQL-Gateway
        ↓
Power BI Dataflow Gen1
        ↓
Power BI Desktop import model
```

## Dimension Tables To Create

Create the calculated tables in `powerbi/semantic_model_dimension_tables.dax` inside Power BI Desktop. The DAX uses the friendly Dataflow entity names imported into Power BI, such as `Claims Financial Summary`, `Return To Work Summary`, and `Statement Of Performance`.

| Dimension | Purpose |
| --- | --- |
| `Dim Reporting Period` | Shared period slicer across claims, finance, performance, reconciliation, and obligations. |
| `Dim Agency` | Shared agency slicer for claims operations, return to work, and claims financial pages. |
| `Dim Business Unit` | Financial claims drill-down by business unit and workplace region. |
| `Dim Workplace Region` | Workplace region slicer for financial claims summary. |
| `Dim Claim Type` | Shared claim type slicer across operational, RTW, and financial summaries. |
| `Dim Claim Status` | Shared claim status slicer for operational and financial summaries. |
| `Dim Liability Status` | Operational liability status slicer. |
| `Dim Injury Type` | Shared injury type and psychological/physical grouping slicer. |
| `Dim Financial Statement Line` | Statement section and line slicer for financial statement and variance views. |
| `Dim Cash Flow Line` | Cash flow section and line slicer. |
| `Dim Liability Component` | Outstanding claims liability component slicer. |
| `Dim Performance Indicator` | Statement of performance indicator metadata. |
| `Dim Reconciliation Category` | Source reconciliation category slicer. |
| `Dim Data Quality Check` | Data quality category, status, and expected-result slicer. |
| `Dim Reporting Obligation` | Reporting obligation group, type, submission status, and approval status slicer. |

## Core Relationships

Use single-direction filtering from dimension tables to imported view tables.

| Dimension column | Fact/view column |
| --- | --- |
| `Dim Reporting Period[Reporting Period]` | every imported table with `reporting_period` |
| `Dim Agency[Agency]` | `Claims Operational Summary[agency_reporting_name]` |
| `Dim Agency[Agency]` | `Return To Work Summary[agency_reporting_name]` |
| `Dim Agency[Agency]` | `Claims Financial Summary[agency_reporting_name]` |
| `Dim Business Unit[Business Unit]` | `Claims Financial Summary[business_unit_reporting_name]` |
| `Dim Workplace Region[Workplace Region]` | `Claims Financial Summary[workplace_region]` |
| `Dim Claim Type[Claim Type]` | `Claims Operational Summary[claim_type_reporting]` |
| `Dim Claim Type[Claim Type]` | `Return To Work Summary[claim_type_reporting]` |
| `Dim Claim Type[Claim Type]` | `Claims Financial Summary[claim_type_reporting]` |
| `Dim Claim Status[Claim Status]` | `Claims Operational Summary[claim_status_reporting]` |
| `Dim Claim Status[Claim Status]` | `Claims Financial Summary[claim_status_reporting]` |
| `Dim Liability Status[Liability Status]` | `Claims Operational Summary[liability_status_reporting]` |
| `Dim Injury Type[Injury Type]` | `Claims Operational Summary[injury_type_reporting]` |
| `Dim Injury Type[Injury Type]` | `Return To Work Summary[injury_type_reporting]` |
| `Dim Injury Type[Injury Type]` | `Claims Financial Summary[injury_type_reporting]` |
| `Dim Financial Statement Line[Statement Line]` | `Financial Income Expenses[statement_line]` |
| `Dim Financial Statement Line[Statement Line]` | `Financial Assets Liabilities[statement_line]` |
| `Dim Financial Statement Line[Statement Line]` | `Financial Budget Variance[statement_line]` |
| `Dim Cash Flow Line[Cash Flow Line]` | `Financial Cash Flows[cash_flow_line]` |
| `Dim Liability Component[Liability Component]` | `Outstanding Claims Liability Note[liability_component_reporting]` |
| `Dim Performance Indicator[Indicator Code]` | `Statement Of Performance[indicator_code]` |
| `Dim Reconciliation Category[Reconciliation Category]` | `Source Reconciliation Summary[reconciliation_category]` |

## Tables To Keep Lightly Connected

Some tables should only connect to `Dim Reporting Period`, or be used as standalone page-level tables:

- `Data Quality Summary`
- `Reporting Obligation Status`
- `Load Audit Summary`
- `Actuarial Valuation Reconciliation`
- `Claims Expense Note`
- `Claims Trend Liability Insight`

These tables have different business grains. Forcing detailed relationships across them can create misleading filters or double-counted totals.

## Interview Explanation

Because the SQL layer already creates curated aggregate views, the Power BI semantic model is intentionally thin. Shared dimensions such as reporting period, agency, claim type, injury type, and financial statement line are used where grains align. Governance and control summaries are kept lightly connected or standalone so the dashboard does not imply false claim-level relationships.
