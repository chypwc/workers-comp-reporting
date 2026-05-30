USE WorkersCompReporting;
GO

/*
    Excel financial and performance pack queries.

    Purpose:
    - provide ready-to-run extracts for the Excel annual-report-style pack;
    - query curated views only;
    - keep worksheet outputs repeatable and easy to validate;
    - avoid rebuilding transformation, reconciliation, or mapping logic here.

    Main sources:
    - dbo.vw_financial_income_expenses;
    - dbo.vw_financial_assets_liabilities;
    - dbo.vw_financial_cash_flows;
    - dbo.vw_financial_budget_variance;
    - dbo.vw_claims_expense_note;
    - dbo.vw_outstanding_claims_liability_note;
    - dbo.vw_actuarial_valuation_reconciliation;
    - dbo.vw_statement_of_performance;
    - dbo.vw_source_reconciliation_summary;
    - dbo.vw_data_quality_summary.

    Important:
    - this script is an extract/query layer, not a mart layer;
    - do not recreate mapping logic here;
    - each result set can become one Excel worksheet or validation tab.
*/

/*
    Worksheet: Income and Expenses.

    Purpose:
    - provide statement lines for the Excel income and expenses worksheet;
    - preserve the curated statement section, line name, amount, and review flag;
    - keep review-required rows visible for caveats.
*/

SELECT
    statement_name,
    statement_section,
    statement_line,
    actual_amount,
    review_required_flag
FROM dbo.vw_financial_income_expenses
ORDER BY
    statement_display_order,
    statement_section,
    statement_line;
GO

/*
    Worksheet: Assets and Liabilities.

    Purpose:
    - provide assets and liabilities lines for the Excel financial pack;
    - keep receivable and outstanding claims liability lines in reporting order;
    - preserve review flags for financial reporting caveats.
*/

SELECT
    statement_name,
    statement_section,
    statement_line,
    statement_amount,
    review_required_flag
FROM dbo.vw_financial_assets_liabilities
ORDER BY
    statement_display_order,
    statement_section,
    statement_line;
GO


/*
    Worksheet: Cash Flows.

    Purpose:
    - provide cash inflow, outflow, and other movement lines for the Excel pack;
    - preserve the curated sign convention from the financial statement view;
    - keep review-required cash flow rows visible for caveats.
*/

SELECT
    cash_flow_section,
    cash_flow_line,
    cash_flow_amount,
    review_required_flag
FROM dbo.vw_financial_cash_flows
ORDER BY
    cash_flow_display_order,
    cash_flow_section,
    cash_flow_line;
GO


/*
    Worksheet: Budget Variance.

    Purpose:
    - provide budget, actual, variance, and variance percentage by statement line;
    - support financial monitoring and annual-report-style variance commentary;
    - keep review-required rows visible, including unmapped or zero-budget actual lines.
*/

SELECT
    statement_name,
    statement_section,
    statement_line,
    budget_amount,
    actual_amount,
    variance_amount,
    variance_percent,
    review_required_flag
FROM dbo.vw_financial_budget_variance
ORDER BY
    statement_display_order,
    statement_section,
    statement_line;
GO


/*
    Worksheet: Claims Expense Note.

    Purpose:
    - provide claims expense note lines for the Excel financial pack;
    - summarize claim cost amounts by claims expense note line;
    - keep classification and payment review counts visible for caveats.
*/

SELECT
    claims_expense_note_line,
    claim_count,
    payment_row_count,
    gross_payment_amount,
    recovery_amount,
    gst_amount,
    net_payment_amount,
    claim_cost_amount,
    excluded_duplicate_payment_row_count,
    excluded_duplicate_gross_payment_amount,
    classification_review_required_count,
    note_line_review_required_flag
FROM dbo.vw_claims_expense_note
ORDER BY
    claims_expense_note_line;
GO


/*
    Worksheet: Outstanding Claims Liability Note.

    Purpose:
    - provide outstanding claims liability note lines for the Excel financial pack;
    - show paid claims, opening liability, closing liability, and movement by component;
    - retain actuarial-support caveat and review flag for interpretation.
*/

SELECT
    liability_component_reporting,
    valuation_row_count,
    paid_claims_amount,
    opening_net_outstanding_liability,
    closing_net_outstanding_liability,
    movement_net_outstanding_liability,
    max_opening_net_liability_variance,
    max_closing_net_liability_variance,
    max_movement_net_liability_variance,
    review_required_flag,
    actuarial_support_caveat
FROM dbo.vw_outstanding_claims_liability_note
ORDER BY
    liability_component_reporting;
GO


/*
    Worksheet: Actuarial Valuation Reconciliation.

    Purpose:
    - provide latest valuation reconciliation results for the Excel pack;
    - show source, target, variance, tolerance, and reconciliation status;
    - keep the actuarial-support caveat visible.
*/

SELECT
    reporting_period,
    reconciliation_run_id,
    reconciliation_run_name,
    reconciliation_category,
    reconciliation_name,
    source_name,
    target_name,
    source_amount,
    target_amount,
    variance_amount,
    tolerance_amount,
    reconciliation_status,
    business_impact,
    recommended_action
FROM dbo.vw_actuarial_valuation_reconciliation
ORDER BY
    reconciliation_name;
GO




/*
    Worksheet: Statement of Performance.

    Purpose:
    - provide performance indicator results for the Excel pack;
    - show numerator, denominator, actual value, target value, and status;
    - keep denominator and performance review flags visible for caveats.
*/

SELECT
    indicator_code,
    indicator_name,
    indicator_group,
    numerator_value,
    denominator_value,
    actual_value,
    target_value,
    reporting_unit,
    target_direction,
    denominator_review_required_flag,
    performance_status
FROM dbo.vw_statement_of_performance
ORDER BY
    indicator_group,
    indicator_code;
GO



/*
    Worksheet: Source Reconciliation Summary.

    Purpose:
    - summarize latest reconciliation status by reporting period and category;
    - show pass/review counts and variance magnitude;
    - support Excel validation and financial reporting caveats.
*/

SELECT
    reporting_period,
    reconciliation_run_id,
    reconciliation_run_name,
    reconciliation_category,
    run_status,
    run_started_at,
    run_completed_at,
    reconciliation_check_count,
    passed_check_count,
    review_check_count,
    total_absolute_variance_amount,
    max_absolute_variance_amount,
    reconciliation_review_required_flag
FROM dbo.vw_source_reconciliation_summary
ORDER BY
    reporting_period,
    reconciliation_category;
GO


/*
    Worksheet: Data Quality Summary.

    Purpose:
    - summarize latest data quality check results for the Excel pack;
    - separate expected review records from unexpected review records;
    - support data quality and privacy-control caveats.
*/

SELECT
    check_run_name,
    check_run_started_at,
    check_run_status,
    check_category,
    check_status,
    expected_result,
    check_count,
    total_failed_or_review_record_count,
    review_check_count,
    expected_review_check_count,
    unexpected_review_check_count,
    expected_review_record_count,
    unexpected_review_record_count,
    quality_review_required_flag
FROM dbo.vw_data_quality_summary
ORDER BY
    check_category,
    expected_result,
    check_status;
GO


/*
    Worksheet: Reporting Obligation Status.

    Purpose:
    - summarize reporting obligations by period, group, type, status, and approval state;
    - show submitted, on-time, overdue, approval, and review-required counts;
    - support governance and reporting-obligation caveats in the Excel pack.
*/

SELECT
    reporting_period,
    obligation_group,
    obligation_type_reporting,
    submission_status_reporting,
    approval_required_flag,
    approval_status_raw,
    obligation_count,
    submitted_count,
    submitted_on_time_count,
    overdue_count,
    approval_required_count,
    approved_count,
    approval_control_issue_count,
    classification_review_required_count,
    obligation_review_required_flag
FROM dbo.vw_reporting_obligation_status
ORDER BY
    reporting_period,
    obligation_group,
    obligation_type_reporting,
    submission_status_reporting,
    approval_required_flag,
    approval_status_raw;
GO



/*
    Excel pack control totals.

    Purpose:
    - provide SQL control totals for the Excel financial and performance pack;
    - support checking exported worksheet totals against curated SQL views;
    - make Excel validation repeatable.
*/

SELECT
    'Income and Expenses' AS worksheet_name,
    COUNT(*) AS row_count,
    SUM(actual_amount) AS primary_amount_total,
    SUM(review_required_flag) AS review_required_count
FROM dbo.vw_financial_income_expenses

UNION ALL

SELECT
    'Assets and Liabilities',
    COUNT(*),
    SUM(statement_amount),
    SUM(review_required_flag)
FROM dbo.vw_financial_assets_liabilities

UNION ALL

SELECT
    'Cash Flows',
    COUNT(*),
    SUM(cash_flow_amount),
    SUM(review_required_flag)
FROM dbo.vw_financial_cash_flows

UNION ALL

SELECT
    'Budget Variance',
    COUNT(*),
    SUM(variance_amount),
    SUM(review_required_flag)
FROM dbo.vw_financial_budget_variance

UNION ALL

SELECT
    'Claims Expense Note',
    COUNT(*),
    SUM(claim_cost_amount),
    SUM(note_line_review_required_flag)
FROM dbo.vw_claims_expense_note

UNION ALL

SELECT
    'Outstanding Claims Liability Note',
    COUNT(*),
    SUM(closing_net_outstanding_liability),
    SUM(review_required_flag)
FROM dbo.vw_outstanding_claims_liability_note

UNION ALL

SELECT
    'Actuarial Valuation Reconciliation',
    COUNT(*),
    SUM(variance_amount),
    SUM(CASE WHEN reconciliation_status = 'Review' THEN 1 ELSE 0 END)
FROM dbo.vw_actuarial_valuation_reconciliation

UNION ALL

SELECT
    'Statement of Performance',
    COUNT(*),
    SUM(actual_value),
    SUM(CASE
            WHEN denominator_review_required_flag = 1
              OR performance_status = 'Review'
            THEN 1
            ELSE 0
        END)
FROM dbo.vw_statement_of_performance

UNION ALL

SELECT
    'Source Reconciliation Summary',
    COUNT(*),
    SUM(total_absolute_variance_amount),
    SUM(reconciliation_review_required_flag)
FROM dbo.vw_source_reconciliation_summary

UNION ALL

SELECT
    'Data Quality Summary',
    COUNT(*),
    SUM(total_failed_or_review_record_count),
    SUM(quality_review_required_flag)
FROM dbo.vw_data_quality_summary

UNION ALL

SELECT
    'Reporting Obligation Status',
    COUNT(*),
    SUM(obligation_count),
    SUM(obligation_review_required_flag)
FROM dbo.vw_reporting_obligation_status;
GO



/*
    Worksheet: Caveats and Interpretation Notes.

    Purpose:
    - provide standard caveats for the Excel financial and performance pack;
    - explain review flags and known limitations;
    - make the workbook easier for stakeholders to interpret.
*/

SELECT
    'Financial statement views' AS caveat_area,
    'Amounts are curated reporting views prepared from synthetic mapped ledger, budget, payment, recovery, GST, investment income, and valuation extracts. They are for portfolio demonstration and annual-report-style analysis, not audited financial statements.' AS caveat_text

UNION ALL

SELECT
    'Budget variance',
    'Budget-to-actual review flags identify material variances or actual activity against zero-budget statement lines. These rows require explanation before stakeholder reporting.'

UNION ALL

SELECT
    'Outstanding claims liability',
    'Outstanding claims liability outputs are actuarial-support extracts only. They are not certified actuarial valuations.'

UNION ALL

SELECT
    'Data quality',
    'Expected review records identify known synthetic control scenarios and privacy governance controls. Unexpected review records identify issues requiring data correction or investigation.'

UNION ALL

SELECT
    'Privacy and FOI controls',
    'FOI-style and external extracts must use de-identified, aggregated outputs with small-count suppression. Direct worker, employee, claim, payment, incident, and raw-record identifiers must not be exposed.'

UNION ALL

SELECT
    'Performance indicators',
    'Performance indicators are calculated from synthetic operational, finance, HR/FTE, conformance, and reporting obligation data. They are suitable for demonstration of reporting logic, not official performance publication.';
GO



/*
    Final Excel pack query validation.

    Purpose:
    - confirm all key Excel source views return rows;
    - confirm review and caveat counts are visible;
    - confirm the Excel pack has enough source data to build from.
*/

SELECT
    'vw_financial_income_expenses' AS source_view,
    COUNT(*) AS row_count,
    SUM(review_required_flag) AS review_or_caveat_count
FROM dbo.vw_financial_income_expenses

UNION ALL

SELECT
    'vw_financial_assets_liabilities',
    COUNT(*),
    SUM(review_required_flag)
FROM dbo.vw_financial_assets_liabilities

UNION ALL

SELECT
    'vw_financial_cash_flows',
    COUNT(*),
    SUM(review_required_flag)
FROM dbo.vw_financial_cash_flows

UNION ALL

SELECT
    'vw_financial_budget_variance',
    COUNT(*),
    SUM(review_required_flag)
FROM dbo.vw_financial_budget_variance

UNION ALL

SELECT
    'vw_claims_expense_note',
    COUNT(*),
    SUM(note_line_review_required_flag)
FROM dbo.vw_claims_expense_note

UNION ALL

SELECT
    'vw_outstanding_claims_liability_note',
    COUNT(*),
    SUM(review_required_flag)
FROM dbo.vw_outstanding_claims_liability_note

UNION ALL

SELECT
    'vw_actuarial_valuation_reconciliation',
    COUNT(*),
    SUM(CASE WHEN reconciliation_status = 'Review' THEN 1 ELSE 0 END)
FROM dbo.vw_actuarial_valuation_reconciliation

UNION ALL

SELECT
    'vw_statement_of_performance',
    COUNT(*),
    SUM(CASE
            WHEN denominator_review_required_flag = 1
              OR performance_status = 'Review'
            THEN 1
            ELSE 0
        END)
FROM dbo.vw_statement_of_performance

UNION ALL

SELECT
    'vw_source_reconciliation_summary',
    COUNT(*),
    SUM(reconciliation_review_required_flag)
FROM dbo.vw_source_reconciliation_summary

UNION ALL

SELECT
    'vw_data_quality_summary',
    COUNT(*),
    SUM(quality_review_required_flag)
FROM dbo.vw_data_quality_summary

UNION ALL

SELECT
    'vw_reporting_obligation_status',
    COUNT(*),
    SUM(obligation_review_required_flag)
FROM dbo.vw_reporting_obligation_status;
GO
