# Raw Excel Extract Field Dictionary

## Purpose

This document records the core fields for each synthetic raw Excel extract.

It should be used together with `docs/synthetic_data_generation_design.md` when generating the synthetic data. The goal is to keep each raw extract realistic, but still manageable and internally consistent.

These are source-like extracts, not final reporting tables. Final financial tables, Power BI measures, FOI-style extracts, and performance indicators should be derived later through SQL staging, mapping, reconciliation, and curated views.

## Design Rules

- Generate core fields first.
- Add optional fields only after the main workflow works.
- Reuse identifiers across extracts to maintain consistency.
- Include source metadata in every file.
- Keep direct worker identifiers out of final reporting outputs.
- Do not generate final report values directly as raw source data.

## Common Metadata Fields

These fields should appear in every raw Excel extract.

| Field | Type | Definition | Synthetic generation note |
| --- | --- | --- | --- |
| `source_system` | Text | Simulated system or business process that produced the extract | Use stable values such as `HR System`, `Claims Admin System`, or `Finance System` |
| `extract_date` | Date | Date the source extract was produced | Usually after the reporting period end |
| `reporting_period` | Text | Reporting period covered by the extract | Use values such as `2025-06` |
| `source_file_name` | Text | Original Excel file name | Match the generated file name |

## `reference_data/worker_reference.xlsx`

| Field | Type | Definition | Synthetic generation note |
| --- | --- | --- | --- |
| `source_worker_id` | Text | Worker ID from the synthetic HR/source system | Primary worker identifier used by source extracts |
| `employee_number` | Text | Synthetic employee number | Sensitive linkable identifier; do not expose in final reporting |
| `worker_surrogate_id` | Text | Reporting-safe worker identifier | Use in SQL marts, Power BI, and controlled extracts |
| `agency_source_code` | Text | Agency code from the source system | Must exist in agency/workplace reference data |
| `business_unit_source_code` | Text | Business unit code from the source system | Must align to agency reference data |
| `workplace_source_code` | Text | Worker home workplace or primary workplace code | Must align to agency/workplace reference data |
| `employment_type` | Choice | Employment arrangement | Example values: `Full-time`, `Part-time`, `Casual`, `Contractor` |
| `fte_fraction` | Number | Worker-level full-time equivalent fraction | Usually between `0.1` and `1.0` |
| `worker_start_date` | Date | Employment start date | Should be before or during the reporting period |
| `worker_end_date` | Date | Employment end date, if applicable | Blank for active workers |
| `date_of_birth_year` | Number | Birth year only | Use year only to reduce identifiability |
| `gender` | Choice | Broad synthetic demographic category | Keep simple and optional for analysis |
| `source_system` | Text | Source system | Common metadata |
| `extract_date` | Date | Extract date | Common metadata |
| `reporting_period` | Text | Reporting period | Common metadata |
| `source_file_name` | Text | Source file name | Common metadata |

## `reference_data/agencies_workplaces_reference.xlsx`

| Field | Type | Definition | Synthetic generation note |
| --- | --- | --- | --- |
| `agency_source_code` | Text | Source agency code | Used by workers, incidents, claims, HR/FTE, and finance records |
| `agency_name_raw` | Text | Raw agency name as received | Include small naming inconsistencies where useful |
| `agency_reporting_name` | Text | Standardised reporting agency name | Used in curated views |
| `business_unit_source_code` | Text | Source business unit code | Belongs to an agency |
| `business_unit_name_raw` | Text | Raw business unit name | Can contain minor inconsistencies |
| `business_unit_reporting_name` | Text | Standardised business unit name | Used in reporting |
| `workplace_source_code` | Text | Source workplace or location code | Used by incidents, claims, and HR/FTE |
| `workplace_name_raw` | Text | Raw workplace name | Can include source-like spelling or naming variation |
| `workplace_reporting_name` | Text | Standardised workplace name | Used in reporting |
| `workplace_type` | Choice | Workplace type | Example values: `Office`, `Depot`, `Field Site`, `Service Centre`, `Other` |
| `workplace_region` | Text | Reporting region | Use ACT-style or simple reporting regions |
| `active_from_date` | Date | Date the reference record became active | Should be before related records |
| `active_to_date` | Date | End date, if inactive | Blank for active records |
| `source_system` | Text | Source system | Common metadata |
| `extract_date` | Date | Extract date | Common metadata |
| `reporting_period` | Text | Reporting period | Common metadata |
| `source_file_name` | Text | Source file name | Common metadata |

## `incidents/incident_extract_2025_06.xlsx`

| Field | Type | Definition | Synthetic generation note |
| --- | --- | --- | --- |
| `source_incident_id` | Text | Source incident identifier | Primary incident identifier |
| `incident_number` | Text | Human-readable incident number | Can differ from `source_incident_id` |
| `source_worker_id` | Text | Worker linked to the incident | Usually exists in worker reference |
| `agency_source_code` | Text | Agency linked to the incident | Must usually exist in reference data |
| `workplace_source_code` | Text | Workplace linked to the incident | Allow small number of missing values for quality checks |
| `incident_date` | Date | Date the incident occurred | Should be on or before reported date |
| `incident_reported_date` | Date | Date the incident was reported | Can be later than incident date |
| `injury_type_raw` | Text | Raw injury type | Include controlled variation |
| `injury_mechanism_raw` | Text | Raw injury mechanism | Include controlled variation |
| `psychological_physical_flag` | Choice | Broad injury grouping | Values such as `Psychological`, `Physical`, `Other` |
| `serious_incident_flag` | Boolean | Indicates serious incident | Used for incidence and performance reporting |
| `lost_time_flag` | Boolean | Indicates time away from work | Should align with `initial_days_lost` |
| `initial_days_lost` | Number | Early estimate of days lost | Usually greater than zero when `lost_time_flag` is true |
| `incident_status_raw` | Text | Raw incident status | Example values: `Open`, `Under Review`, `Closed` |
| `source_system` | Text | Source system | Common metadata |
| `extract_date` | Date | Extract date | Common metadata |
| `reporting_period` | Text | Reporting period | Common metadata |
| `source_file_name` | Text | Source file name | Common metadata |

## `injury_management/injury_management_cases_2025_06.xlsx`

| Field | Type | Definition | Synthetic generation note |
| --- | --- | --- | --- |
| `source_case_id` | Text | Source injury management case identifier | Primary case identifier |
| `case_number` | Text | Human-readable case number | Can differ from `source_case_id` |
| `source_incident_id` | Text | Linked incident identifier | May be blank if no incident match exists |
| `source_claim_id` | Text | Linked claim identifier | May be blank before a claim is lodged |
| `source_worker_id` | Text | Worker linked to the case | Must usually exist in worker reference |
| `agency_source_code` | Text | Agency linked to the case | Must usually exist in reference data |
| `workplace_source_code` | Text | Workplace linked to the case | Can be missing in a small number of records |
| `case_open_date` | Date | Date the case opened | Should be on or after incident date where linked |
| `case_close_date` | Date | Date the case closed | Blank for active cases |
| `case_status_raw` | Text | Raw case status | Example values: `Open`, `Active`, `Closed`, `On Hold` |
| `case_type_raw` | Text | Raw case type | Example values: `Early Intervention`, `Return to Work`, `Complex Case` |
| `initial_contact_date` | Date | Date initial contact was made | Used for timeliness checks |
| `return_to_work_plan_required_flag` | Boolean | Indicates if a return-to-work plan is required | More common for lost-time claims |
| `return_to_work_plan_start_date` | Date | Date return-to-work plan started | Blank if no plan required |
| `return_to_work_goal_date` | Date | Target return-to-work date | Should be after plan start date |
| `actual_return_to_work_date` | Date | Actual return-to-work date | Blank if not returned yet |
| `capacity_status_raw` | Text | Raw work capacity status | Example values: `Full Capacity`, `Partial Capacity`, `No Capacity` |
| `suitable_duties_flag` | Boolean | Indicates suitable duties were arranged | Useful for return-to-work analysis |
| `days_lost_to_date` | Number | Days lost recorded on the case | Should broadly align to claims data |
| `case_review_due_date` | Date | Next review due date | Used for overdue review checks |
| `case_review_completed_date` | Date | Review completion date | Can be blank or late |
| `source_system` | Text | Source system | Common metadata |
| `extract_date` | Date | Extract date | Common metadata |
| `reporting_period` | Text | Reporting period | Common metadata |
| `source_file_name` | Text | Source file name | Common metadata |

## `claims/claims_extract_2025_06.xlsx`

| Field | Type | Definition | Synthetic generation note |
| --- | --- | --- | --- |
| `source_claim_id` | Text | Source claim identifier | Primary claim identifier |
| `claim_number` | Text | Human-readable claim number | Used across claim extracts |
| `source_incident_id` | Text | Linked incident identifier | Most claims should link to an incident |
| `source_worker_id` | Text | Worker linked to the claim | Must exist in worker reference |
| `agency_source_code` | Text | Agency linked to the claim | Must usually exist in reference data |
| `workplace_source_code` | Text | Workplace linked to the claim | Can be missing in a small number of records |
| `claim_lodgement_date` | Date | Date the claim was lodged | Should be on or after incident date where linked |
| `claim_accepted_date` | Date | Date the claim was accepted | Required for accepted claims |
| `claim_closed_date` | Date | Date the claim was closed | Required for closed claims |
| `claim_status_raw` | Text | Current raw claim status | Should match latest status history row |
| `claim_type_raw` | Text | Raw claim type | Example values: `Lost Time`, `Medical Only`, `Common Law` |
| `liability_status_raw` | Text | Raw liability status | Example values: `Accepted`, `Pending`, `Rejected` |
| `injury_type_raw` | Text | Raw injury type | Should broadly align to incident data |
| `psychological_physical_flag` | Choice | Broad injury grouping | Should broadly align to incident data |
| `lost_time_flag` | Boolean | Indicates lost-time claim | Should align to days lost |
| `days_lost_to_date` | Number | Days lost to extract date | Usually greater than zero for lost-time claims |
| `source_system` | Text | Source system | Common metadata |
| `extract_date` | Date | Extract date | Common metadata |
| `reporting_period` | Text | Reporting period | Common metadata |
| `source_file_name` | Text | Source file name | Common metadata |

## `claims/claim_status_history_2025_06.xlsx`

| Field | Type | Definition | Synthetic generation note |
| --- | --- | --- | --- |
| `source_status_history_id` | Text | Source status history row identifier | Primary row identifier |
| `source_claim_id` | Text | Linked claim identifier | Must usually exist in claims extract |
| `claim_number` | Text | Human-readable claim number | Should match claims extract |
| `status_raw` | Text | Claim status for the period | Example values: `Lodged`, `Accepted`, `Active`, `Closed`, `Rejected` |
| `status_start_date` | Date | Date the status started | Status periods should be sequential |
| `status_end_date` | Date | Date the status ended | Blank for current status |
| `status_reason_raw` | Text | Source reason for status change | Optional but useful for lifecycle analysis |
| `source_system` | Text | Source system | Common metadata |
| `extract_date` | Date | Extract date | Common metadata |
| `reporting_period` | Text | Reporting period | Common metadata |
| `source_file_name` | Text | Source file name | Common metadata |

## `payments/claim_payments_2025_06.xlsx`

| Field | Type | Definition | Synthetic generation note |
| --- | --- | --- | --- |
| `source_payment_id` | Text | Source payment transaction identifier | Primary payment identifier |
| `source_claim_id` | Text | Linked claim identifier | Must usually exist in claims extract |
| `claim_number` | Text | Human-readable claim number | Should match claims extract |
| `source_worker_id` | Text | Worker linked to the payment through the claim | Should match claims extract |
| `agency_source_code` | Text | Agency linked to the payment through the claim | Used for agency-level payment reporting |
| `business_unit_source_code` | Text | Business unit linked to the payment through the claim | Used for internal management reporting |
| `workplace_source_code` | Text | Workplace linked to the payment through the claim | Used for workplace-level reporting |
| `payment_date` | Date | Date payment was made | Usually on or after claim lodgement date |
| `posting_date` | Date | Date payment was posted to finance | Can be later than payment date |
| `payment_category_raw` | Text | Raw payment category | Example values: `Weekly Compensation`, `Medical`, `Legal` |
| `payment_status_raw` | Text | Raw payment status | Example values: `Paid`, `Reversed`, `Cancelled`, `Adjusted` |
| `payment_amount` | Number | Gross payment amount | Negative for reversals if used |
| `recovery_amount` | Number | Recovery amount related to the payment | Usually zero or positive |
| `gst_amount` | Number | GST component where applicable | Usually populated for medical, rehabilitation, legal, or other service payments |
| `financial_year` | Text | Financial year for reporting | Derive from payment or posting date |
| `source_system` | Text | Source system | Common metadata |
| `extract_date` | Date | Extract date | Common metadata |
| `reporting_period` | Text | Reporting period | Common metadata |
| `source_file_name` | Text | Source file name | Common metadata |

## `finance_ledger/general_ledger_2025_06.xlsx`

| Field | Type | Definition | Synthetic generation note |
| --- | --- | --- | --- |
| `source_gl_id` | Text | Source general ledger row identifier | Primary ledger row identifier |
| `journal_id` | Text | Finance journal identifier | Can group multiple ledger rows |
| `financial_year` | Text | Financial year | Derived from the finance period for reporting |
| `account_code` | Text | Finance account code | Must map to financial statement lines later |
| `account_name_raw` | Text | Raw finance account name | Source-like label |
| `cost_centre_code` | Text | Finance cost centre | May map to agency or program |
| `fund_code` | Text | Fund or entity code | Used for financial grouping |
| `posting_date` | Date | Date posted to finance system | Can fall shortly after month end during reporting cut-off |
| `period` | Text | Finance period | Example: `2025-06` |
| `debit_amount` | Number | Debit amount | Should reconcile with credit and net amount logic |
| `credit_amount` | Number | Credit amount | Should reconcile with debit and net amount logic |
| `net_amount` | Number | Net transaction amount | Calculate consistently from debit and credit |
| `transaction_description` | Text | Source transaction description | Useful for source-like realism |
| `source_system` | Text | Source system | Common metadata |
| `extract_date` | Date | Extract date | Common metadata |
| `reporting_period` | Text | Reporting period | Common metadata |
| `source_file_name` | Text | Source file name | Common metadata |

## `budget/budget_extract_2025_06.xlsx`

| Field | Type | Definition | Synthetic generation note |
| --- | --- | --- | --- |
| `source_budget_id` | Text | Source budget row identifier | Primary budget row identifier |
| `financial_year` | Text | Financial year | Should match ledger year |
| `period` | Text | Budget period | Example: `2025-06` or full-year budget |
| `account_code` | Text | Finance account code | Should map to same financial statement lines as actuals |
| `account_name_raw` | Text | Raw account name | Source-like label |
| `cost_centre_code` | Text | Finance cost centre | Should align to ledger where useful |
| `agency_source_code` | Text | Agency linked to the budget row | Should align to ledger and reference data |
| `business_unit_source_code` | Text | Business unit linked to the budget row | Should align to ledger and reference data |
| `fund_code` | Text | Fund or entity code | Should align to ledger where useful |
| `budget_amount` | Number | Budget amount | Plausible but not identical to actuals |
| `budget_version` | Choice | Budget version | Example values: `Original Budget`, `Revised Budget`, `Forecast` |
| `source_system` | Text | Source system | Common metadata |
| `extract_date` | Date | Extract date | Common metadata |
| `reporting_period` | Text | Reporting period | Common metadata |
| `source_file_name` | Text | Source file name | Common metadata |

## `valuation/claim_liability_valuation_2025_06.xlsx`

| Field | Type | Definition | Synthetic generation note |
| --- | --- | --- | --- |
| `source_valuation_id` | Text | Source valuation row identifier | Primary valuation row identifier |
| `valuation_date` | Date | Date of valuation extract | Usually financial year-end or reporting date |
| `financial_year` | Text | Financial year supported by valuation | Should align to financial pack |
| `accident_year` | Number | Year incident or claim occurred | Used for cohort and development analysis |
| `claim_cohort` | Text | Grouping used for valuation support | Example: accident year plus injury group |
| `liability_component_raw` | Text | Raw liability component | Example: `Weekly Compensation`, `Medical`, `Legal` |
| `paid_claims_amount` | Number | Net paid claims amount for the cohort | Should reconcile to claim payment transactions by cohort |
| `paid_recoveries` | Number | Paid recoveries for the cohort | Should reconcile to payment recovery amounts by cohort |
| `opening_gross_outstanding_liability` | Number | Opening gross expected future claim cost | Used to calculate liability movement |
| `opening_expected_recoveries` | Number | Opening expected future recoveries | Used to calculate opening net liability |
| `opening_net_outstanding_liability` | Number | Opening net outstanding liability | Opening gross liability minus opening expected recoveries |
| `gross_outstanding_liability` | Number | Closing gross expected future claim cost | Should be non-negative |
| `expected_recoveries` | Number | Closing expected future recoveries | Should usually be non-negative |
| `net_outstanding_liability` | Number | Closing net outstanding liability | Closing gross liability minus closing expected recoveries |
| `movement_net_outstanding_liability` | Number | Movement in net outstanding liability | Closing net liability minus opening net liability |
| `discount_rate` | Number | Synthetic discount assumption | Document as synthetic assumption |
| `inflation_rate` | Number | Synthetic inflation assumption | Document as synthetic assumption |
| `paid_claims_amount` | Number | Net paid claims amount for the cohort | Should reconcile to claim payment transactions by cohort |
| `paid_recoveries` | Number | Paid recoveries for the cohort | Should reconcile to payment recovery amounts by cohort |
| `source_system` | Text | Source system | Common metadata |
| `extract_date` | Date | Extract date | Common metadata |
| `reporting_period` | Text | Reporting period | Common metadata |
| `source_file_name` | Text | Source file name | Common metadata |

## `hr_fte/hr_fte_reference_2025_06.xlsx`

| Field | Type | Definition | Synthetic generation note |
| --- | --- | --- | --- |
| `source_fte_id` | Text | Source HR/FTE row identifier | Primary FTE row identifier |
| `financial_year` | Text | Financial year | Should align to incident and performance reporting |
| `period` | Text | HR/FTE period | Example: `2025-06` |
| `agency_source_code` | Text | Agency code | Must exist in reference data |
| `business_unit_source_code` | Text | Business unit code | Must exist in reference data |
| `workplace_source_code` | Text | Workplace code | Must exist in reference data and should be derived from worker primary workplace assignments |
| `headcount` | Number | Number of workers | Should usually be greater than or equal to FTE |
| `fte` | Number | Full-time equivalent workforce | Used for incidence rates |
| `source_system` | Text | Source system | Common metadata |
| `extract_date` | Date | Extract date | Common metadata |
| `reporting_period` | Text | Reporting period | Common metadata |
| `source_file_name` | Text | Source file name | Common metadata |

## `conformance/conformance_assessments_2025_06.xlsx`

| Field | Type | Definition | Synthetic generation note |
| --- | --- | --- | --- |
| `source_assessment_id` | Text | Source assessment row identifier | Primary conformance row identifier |
| `financial_year` | Text | Financial year | Should align to statement of performance |
| `assessment_period` | Text | Period assessed | Example: `2024-25 Q4` |
| `agency_source_code` | Text | Agency assessed | Must usually exist in reference data |
| `agency_reporting_name` | Text | Reporting name for the agency assessed | Should align to reference data |
| `assessment_type` | Choice | Type of assessment | Example values: `Rehabilitation Management`, `Claims Management` |
| `assessment_date` | Date | Date assessment occurred | Should fall within or after the assessed period |
| `conformance_score` | Number | Numeric score | Use a consistent scale such as 0-100 |
| `conformance_rating_raw` | Text | Raw rating | Example values: `Meets`, `Partially Meets`, `Does Not Meet` |
| `target_score` | Number | Target score | Used for performance comparison |
| `assessor_team` | Text | Team or function completing assessment | Synthetic business label |
| `source_system` | Text | Source system | Common metadata |
| `extract_date` | Date | Extract date | Common metadata |
| `reporting_period` | Text | Reporting period | Common metadata |
| `source_file_name` | Text | Source file name | Common metadata |

## `reporting_requests/reporting_requests_2025_06.xlsx`

| Field | Type | Definition | Synthetic generation note |
| --- | --- | --- | --- |
| `source_request_id` | Text | Source request row identifier | Primary request identifier |
| `request_reference` | Text | Human-readable request reference | Example: `REQ-2025-001` |
| `request_received_date` | Date | Date request was received | Should be on or before due date |
| `request_due_date` | Date | Date response is due | Used for overdue checks |
| `request_type_raw` | Text | Raw request type | Example values: `FOI-style`, `Regulatory`, `Partner`, `Finance` |
| `requester_type_raw` | Text | Type of requester | Example values: `Internal`, `External Partner`, `Public Request` |
| `business_area_raw` | Text | Business area or team involved | Source-like label |
| `request_status_raw` | Text | Raw request status | Example values: `Received`, `In Progress`, `Completed`, `Overdue` |
| `priority_raw` | Text | Raw priority | Example values: `Low`, `Medium`, `High`, `Critical` |
| `data_required_summary` | Text | Short summary of requested data | Keep synthetic and non-identifying |
| `personal_information_requested_flag` | Boolean | Indicates if personal information was requested | Should trigger disclosure review |
| `disclosure_review_required_flag` | Boolean | Indicates privacy/disclosure review requirement | Usually true for FOI-style or personal information requests |
| `approved_for_release_flag` | Boolean | Indicates whether release was approved | Should usually be true only after review |
| `completed_date` | Date | Date request was completed | Blank for open requests |
| `source_system` | Text | Source system | Common metadata |
| `extract_date` | Date | Extract date | Common metadata |
| `reporting_period` | Text | Reporting period | Common metadata |
| `source_file_name` | Text | Source file name | Common metadata |

## `reporting_obligations/reporting_obligations_2025_06.xlsx`

| Field | Type | Definition | Synthetic generation note |
| --- | --- | --- | --- |
| `source_obligation_id` | Text | Source obligation row identifier | Primary obligation identifier |
| `obligation_name` | Text | Name of reporting obligation | Example: annual financial pack or quarterly partner report |
| `obligation_type_raw` | Text | Raw obligation type | Example values: `Financial reporting`, `Regulatory submission`, `Partner report` |
| `recipient_raw` | Text | Recipient or stakeholder | Keep as synthetic organisation label |
| `frequency_raw` | Text | Reporting frequency | Example values: `Monthly`, `Quarterly`, `Annual`, `Ad hoc` |
| `reporting_period` | Text | Period covered by obligation | Example: `2025-06` |
| `due_date` | Date | Due date | Used for overdue checks |
| `business_owner_raw` | Text | Business owner | Use team or role labels, not real names |
| `data_owner_raw` | Text | Data owner | Use team or role labels |
| `approval_required_flag` | Boolean | Indicates approval is required | External reports usually require approval |
| `approval_status_raw` | Text | Raw approval status | Example values: `Draft`, `Under Review`, `Approved` |
| `submission_status_raw` | Text | Raw submission status | Example values: `Not Due`, `Submitted`, `Overdue` |
| `submitted_date` | Date | Date submitted | Blank if not submitted |
| `source_system` | Text | Source system | Common metadata |
| `extract_date` | Date | Extract date | Common metadata |
| `source_file_name` | Text | Source file name | Common metadata |

## `finance_ledger/investment_income_2025_06.xlsx`

| Field | Type | Definition | Synthetic generation note |
| --- | --- | --- | --- |
| `source_investment_id` | Text | Source investment income row identifier | Primary investment income row identifier |
| `financial_year` | Text | Financial year | Should align to finance ledger |
| `period` | Text | Finance period | Example: `2025-06` |
| `transaction_date` | Date | Date income transaction occurred | Should be before or equal to posting date |
| `posting_date` | Date | Date income posted to finance | Should align to reporting period |
| `investment_account_code` | Text | Investment or income account code | Should map to investment income reporting line |
| `investment_account_name_raw` | Text | Raw investment account name | Source-like label |
| `income_category_raw` | Text | Raw income category | Example values: `Bank Interest`, `Investment Interest`, `Distribution Income` |
| `income_amount` | Number | Income amount | Usually positive unless reversal or loss is included |
| `fund_code` | Text | Fund or entity code | Should align to finance ledger where useful |
| `source_system` | Text | Source system | Common metadata |
| `extract_date` | Date | Extract date | Common metadata |
| `reporting_period` | Text | Reporting period | Common metadata |
| `source_file_name` | Text | Source file name | Common metadata |

## Minimum Viable Extract Set

The core project can proceed with these extracts first:

- worker reference;
- agency/workplace reference;
- incidents;
- injury management cases;
- claims;
- claim status history;
- claim payments;
- general ledger;
- budget;
- valuation;
- HR/FTE;
- conformance assessments;
- reporting requests;
- reporting obligations;
- investment income.

A separate return-to-work plan extract can be added later if needed. For the minimum viable build, return-to-work fields are included in the injury management case extract.
