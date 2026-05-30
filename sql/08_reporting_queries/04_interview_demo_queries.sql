/*
    Interview demonstration queries.

    Purpose:
    - provide a short, presentation-friendly walkthrough of the project outputs;
    - show how the curated SQL views support finance, operations, performance,
      data quality, reporting obligations, reconciliation, and FOI/privacy controls;
    - keep the examples suitable for interview discussion rather than Excel or Power BI extracts.

    Note:
    - these queries use the curated views directly;
    - they are not intended to replace the Power BI model or Excel reporting pack;
    - use them to explain the design, controls, and business value of the project.
*/

USE WorkersCompReporting;
GO

/*
    1. Curated output inventory.

    Interview use:
    - start with this block to show the reporting layer is broad, organised,
      and built from reusable curated views;
    - use the row counts to explain which outputs are detailed analytic views
      and which outputs are compact validation or control summaries.
*/

SELECT
    output_area,
    curated_view_name,
    output_type,
    row_count,
    interview_talking_point
FROM (
    SELECT
        'Financial reporting' AS output_area,
        'dbo.vw_financial_income_expenses' AS curated_view_name,
        'Excel / analysis view' AS output_type,
        COUNT(*) AS row_count,
        'Income and expense statement lines for Excel-style financial reporting.' AS interview_talking_point
    FROM dbo.vw_financial_income_expenses

    UNION ALL

    SELECT
        'Financial reporting',
        'dbo.vw_financial_assets_liabilities',
        'Excel / analysis view',
        COUNT(*),
        'Assets and liabilities statement lines for financial position reporting.'
    FROM dbo.vw_financial_assets_liabilities

    UNION ALL

    SELECT
        'Financial reporting',
        'dbo.vw_financial_cash_flows',
        'Excel / analysis view',
        COUNT(*),
        'Cash flow statement lines with mapped sections and display order.'
    FROM dbo.vw_financial_cash_flows

    UNION ALL

    SELECT
        'Claims operations',
        'dbo.vw_claims_operational_summary',
        'Power BI source view',
        COUNT(*),
        'Aggregated claims activity for operational dashboards and validation cards.'
    FROM dbo.vw_claims_operational_summary

    UNION ALL

    SELECT
        'Claims operations',
        'dbo.vw_return_to_work_summary',
        'Power BI source view',
        COUNT(*),
        'Return-to-work and injury management measures for dashboard slicing.'
    FROM dbo.vw_return_to_work_summary

    UNION ALL

    SELECT
        'Claims finance',
        'dbo.vw_claims_financial_summary',
        'Power BI source view',
        COUNT(*),
        'Claim payment, recovery, GST, net cost, and review-control measures.'
    FROM dbo.vw_claims_financial_summary

    UNION ALL

    SELECT
        'Performance',
        'dbo.vw_statement_of_performance',
        'Executive reporting view',
        COUNT(*),
        'Statement of performance indicators with target and status classification.'
    FROM dbo.vw_statement_of_performance

    UNION ALL

    SELECT
        'Governance',
        'dbo.vw_data_quality_summary',
        'Control summary view',
        COUNT(*),
        'Data quality checks separated into expected and unexpected review records.'
    FROM dbo.vw_data_quality_summary

    UNION ALL

    SELECT
        'Governance',
        'dbo.vw_reporting_obligation_status',
        'Control summary view',
        COUNT(*),
        'Reporting obligations grouped by status, timeliness, and approval controls.'
    FROM dbo.vw_reporting_obligation_status

    UNION ALL

    SELECT
        'FOI / privacy',
        'dbo.vw_foi_extract_deidentified',
        'De-identified release view',
        COUNT(*),
        'Aggregated FOI extract with small-count suppression and no direct identifiers.'
    FROM dbo.vw_foi_extract_deidentified
) AS inventory
ORDER BY
    output_area,
    curated_view_name;
GO

/*
    2. Financial reporting story.

    Interview use:
    - show that the curated layer can support statutory-style financial packs;
    - explain how mapped statement lines, budget variance, and review flags
      make the outputs audit-friendly rather than just aggregated numbers.
*/

SELECT
    'Income and expenses' AS financial_area,
    reporting_period,
    financial_year,
    statement_section,
    statement_line,
    source_row_count,
    actual_amount,
    review_required_row_count,
    review_required_flag
FROM dbo.vw_financial_income_expenses
ORDER BY
    reporting_period,
    statement_display_order;
GO

SELECT
    'Assets and liabilities' AS financial_area,
    reporting_period,
    financial_year,
    statement_section,
    statement_line,
    source_row_count,
    statement_amount,
    review_required_row_count,
    review_required_flag
FROM dbo.vw_financial_assets_liabilities
ORDER BY
    reporting_period,
    statement_display_order;
GO

SELECT
    'Cash flows' AS financial_area,
    reporting_period,
    financial_year,
    cash_flow_section,
    cash_flow_line,
    source_row_count,
    cash_flow_amount,
    review_required_row_count,
    review_required_flag
FROM dbo.vw_financial_cash_flows
ORDER BY
    reporting_period,
    cash_flow_display_order;
GO

SELECT
    'Budget variance focus' AS financial_area,
    reporting_period,
    statement_section,
    statement_line,
    actual_amount,
    budget_amount,
    variance_amount,
    variance_percent,
    budget_review_required_row_count,
    actual_review_required_row_count,
    review_required_flag,
    CASE
        WHEN budget_amount = 0 AND actual_amount <> 0 THEN 'Actual recorded against zero budget'
        WHEN ABS(variance_amount) > 0 THEN 'Actual and budget differ'
        WHEN review_required_flag = 1 THEN 'Classification review required'
        ELSE 'No issue highlighted'
    END AS interview_caveat
FROM dbo.vw_financial_budget_variance
WHERE
    review_required_flag = 1
    OR ABS(variance_amount) > 0
ORDER BY
    ABS(variance_amount) DESC;
GO



/*
    3. Claims operations and return-to-work story.

    Interview use:
    - show how the operational mart supports executive KPIs and drill-down;
    - use the first result set for headline cards;
    - use the ranked slices to explain where lost-time, serious incidents,
      and return-to-work pressure are concentrated.
*/

SELECT
    'Operational claims headline' AS demo_area,
    SUM(claim_count) AS total_claim_count,
    SUM(lost_time_claim_count) AS total_lost_time_claim_count,
    SUM(serious_incident_claim_count) AS total_serious_incident_claim_count,
    SUM(total_days_lost) AS total_days_lost,
    CAST(
        SUM(total_days_lost) * 1.0
        / NULLIF(SUM(lost_time_claim_count), 0)
        AS DECIMAL(10, 2)
    ) AS average_days_lost_per_lost_time_claim,
    SUM(claim_classification_review_count) AS claim_classification_review_count,
    SUM(incident_classification_review_count) AS incident_classification_review_count,
    SUM(incident_missing_workplace_count) AS incident_missing_workplace_count,
    SUM(incident_negative_report_lag_count) AS incident_negative_report_lag_count
FROM dbo.vw_claims_operational_summary;
GO

SELECT TOP 10
    'Highest lost-time claim groups' AS demo_area,
    reporting_period,
    agency_reporting_name,
    claim_type_reporting,
    claim_status_reporting,
    liability_status_reporting,
    injury_type_group,
    claim_count,
    lost_time_claim_count,
    serious_incident_claim_count,
    total_days_lost,
    average_days_lost,
    claim_classification_review_count,
    incident_classification_review_count
FROM dbo.vw_claims_operational_summary
ORDER BY
    lost_time_claim_count DESC,
    total_days_lost DESC,
    claim_count DESC;
GO

SELECT
    'Return-to-work headline' AS demo_area,
    SUM(claim_count) AS total_claim_count,
    SUM(claims_with_injury_management_count) AS claims_with_injury_management_count,
    SUM(claims_with_active_injury_management_count) AS claims_with_active_injury_management_count,
    SUM(return_to_work_plan_required_count) AS return_to_work_plan_required_count,
    SUM(return_to_work_achieved_count) AS return_to_work_achieved_count,
    CAST(
        SUM(return_to_work_achieved_count) * 1.0
        / NULLIF(SUM(return_to_work_plan_required_count), 0)
        AS DECIMAL(10, 4)
    ) AS return_to_work_rate,
    SUM(lost_time_claim_count) AS lost_time_claim_count,
    SUM(total_days_lost) AS total_days_lost
FROM dbo.vw_return_to_work_summary;
GO

SELECT TOP 10
    'Return-to-work pressure groups' AS demo_area,
    reporting_period,
    agency_reporting_name,
    injury_type_group,
    injury_type_reporting,
    claim_type_reporting,
    claim_count,
    claims_with_injury_management_count,
    claims_with_active_injury_management_count,
    return_to_work_plan_required_count,
    return_to_work_achieved_count,
    return_to_work_rate,
    lost_time_claim_count,
    total_days_lost,
    average_days_lost_for_lost_time_claims
FROM dbo.vw_return_to_work_summary
WHERE return_to_work_plan_required_count > 0
ORDER BY
    return_to_work_rate ASC,
    return_to_work_plan_required_count DESC,
    total_days_lost DESC;
GO



/*
    4. Claims financial and payment-control story.

    Interview use:
    - connect operational claims activity to payment, recovery, GST, and net cost;
    - show that the financial mart includes payment quality controls,
      not just dollar totals;
    - use the ranked slice to discuss where claim costs and high-cost claims
      are concentrated.
*/

SELECT
    'Claims financial headline' AS demo_area,
    SUM(claim_count) AS total_claim_count,
    SUM(lost_time_claim_count) AS total_lost_time_claim_count,
    SUM(high_cost_claim_count) AS high_cost_claim_count,
    SUM(total_days_lost) AS total_days_lost,
    SUM(gross_payment_amount) AS gross_payment_amount,
    SUM(recovery_amount) AS recovery_amount,
    SUM(gst_amount) AS gst_amount,
    SUM(net_payment_amount) AS net_payment_amount,
    SUM(claim_cost_amount) AS claim_cost_amount,
    CAST(
        SUM(claim_cost_amount) * 1.0
        / NULLIF(SUM(claim_count), 0)
        AS DECIMAL(18, 2)
    ) AS average_claim_cost_amount,
    SUM(duplicate_extra_payment_row_count) AS duplicate_extra_payment_row_count,
    SUM(payment_category_review_required_count) AS payment_category_review_required_count,
    SUM(payment_review_claim_count) AS payment_review_claim_count,
    SUM(claim_classification_review_count) AS claim_classification_review_count
FROM dbo.vw_claims_financial_summary;
GO

SELECT TOP 10
    'Highest claim cost groups' AS demo_area,
    reporting_period,
    agency_reporting_name,
    business_unit_reporting_name,
    workplace_region,
    claim_type_group,
    injury_type_group,
    psychological_physical_group,
    claim_status_group,
    claim_count,
    lost_time_claim_count,
    high_cost_claim_count,
    total_days_lost,
    gross_payment_amount,
    recovery_amount,
    gst_amount,
    net_payment_amount,
    claim_cost_amount,
    average_claim_cost_amount,
    high_cost_threshold_p90,
    duplicate_extra_payment_row_count,
    payment_category_review_required_count,
    payment_review_claim_count,
    claim_classification_review_count
FROM dbo.vw_claims_financial_summary
ORDER BY
    claim_cost_amount DESC,
    high_cost_claim_count DESC,
    claim_count DESC;
GO

SELECT TOP 20
    'Payment control focus' AS demo_area,
    reporting_period,
    agency_reporting_name,
    claim_type_group,
    injury_type_group,
    claim_status_group,
    claim_count,
    claim_cost_amount,
    duplicate_extra_payment_row_count,
    payment_category_review_required_count,
    payment_review_claim_count,
    claim_classification_review_count
FROM dbo.vw_claims_financial_summary
WHERE
    duplicate_extra_payment_row_count > 0
    OR payment_category_review_required_count > 0
    OR payment_review_claim_count > 0
    OR claim_classification_review_count > 0
ORDER BY
    duplicate_extra_payment_row_count DESC,
    payment_review_claim_count DESC,
    payment_category_review_required_count DESC,
    claim_cost_amount DESC;
GO


/*
    5. Performance and reporting-obligation story.

    Interview use:
    - show how operational, financial, and compliance measures roll into
      executive performance reporting;
    - use the below-target rows to explain management attention areas;
    - use the obligation review rows to show due-date, approval, and
      classification controls.
*/

SELECT
    'Statement of performance headline' AS demo_area,
    reporting_period,
    COUNT(*) AS indicator_count,
    SUM(CASE WHEN performance_status = 'Meets target' THEN 1 ELSE 0 END)
        AS meets_target_count,
    SUM(CASE WHEN performance_status = 'Below target' THEN 1 ELSE 0 END)
        AS below_target_count,
    SUM(CASE WHEN performance_status = 'Reported' THEN 1 ELSE 0 END)
        AS reported_count,
    SUM(CASE WHEN performance_status = 'Review' THEN 1 ELSE 0 END)
        AS review_count,
    SUM(CASE WHEN denominator_review_required_flag = 1 THEN 1 ELSE 0 END)
        AS denominator_review_required_count
FROM dbo.vw_statement_of_performance
GROUP BY
    reporting_period;
GO


SELECT
    'Performance attention areas' AS demo_area,
    reporting_period,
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
WHERE
    performance_status IN ('Below target', 'Review')
    OR denominator_review_required_flag = 1
ORDER BY
    display_order,
    indicator_code;
GO


SELECT
    'Reporting obligations headline' AS demo_area,
    reporting_period,
    SUM(obligation_count) AS obligation_count,
    SUM(submitted_count) AS submitted_count,
    SUM(submitted_on_time_count) AS submitted_on_time_count,
    SUM(overdue_count) AS overdue_count,
    SUM(approval_required_count) AS approval_required_count,
    SUM(approved_count) AS approved_count,
    SUM(approval_control_issue_count) AS approval_control_issue_count,
    SUM(classification_review_required_count) AS classification_review_required_count,
    SUM(CASE WHEN obligation_review_required_flag = 1 THEN 1 ELSE 0 END)
        AS review_required_group_count
FROM dbo.vw_reporting_obligation_status
GROUP BY
    reporting_period;
GO


SELECT
    'Reporting obligation review focus' AS demo_area,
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
WHERE obligation_review_required_flag = 1
ORDER BY
    overdue_count DESC,
    approval_control_issue_count DESC,
    classification_review_required_count DESC,
    obligation_count DESC;
GO




/*
    6. Data quality and source reconciliation story.

    Interview use:
    - show that the project includes operational controls around load completeness,
      expected data quality findings, and source-to-target reconciliation;
    - explain that expected review records are known synthetic/control scenarios,
      while unexpected review records would require investigation.
*/

SELECT
    'Load audit headline' AS demo_area,
    reporting_period,
    COUNT(*) AS loaded_file_count,
    SUM(source_row_count) AS source_row_count,
    SUM(loaded_row_count) AS loaded_row_count,
    SUM(rejected_row_count) AS rejected_row_count,
    SUM(loaded_minus_source_row_count) AS loaded_minus_source_row_count,
    SUM(load_review_required_flag) AS load_review_required_file_count
FROM dbo.vw_load_audit_summary
GROUP BY
    reporting_period;
GO

SELECT
    'Data quality headline' AS demo_area,
    check_run_name,
    check_run_status,
    SUM(check_count) AS check_count,
    SUM(total_failed_or_review_record_count) AS total_failed_or_review_record_count,
    SUM(review_check_count) AS review_check_count,
    SUM(expected_review_check_count) AS expected_review_check_count,
    SUM(unexpected_review_check_count) AS unexpected_review_check_count,
    SUM(expected_review_record_count) AS expected_review_record_count,
    SUM(unexpected_review_record_count) AS unexpected_review_record_count,
    SUM(CASE WHEN quality_review_required_flag = 1 THEN 1 ELSE 0 END)
        AS review_required_group_count
FROM dbo.vw_data_quality_summary
GROUP BY
    check_run_name,
    check_run_status;
GO

SELECT
    'Data quality review focus' AS demo_area,
    check_run_name,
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
WHERE quality_review_required_flag = 1
ORDER BY
    unexpected_review_record_count DESC,
    expected_review_record_count DESC,
    check_category;
GO

SELECT
    'Source reconciliation headline' AS demo_area,
    reporting_period,
    COUNT(*) AS reconciliation_category_count,
    SUM(reconciliation_check_count) AS reconciliation_check_count,
    SUM(passed_check_count) AS passed_check_count,
    SUM(review_check_count) AS review_check_count,
    SUM(total_absolute_variance_amount) AS total_absolute_variance_amount,
    MAX(max_absolute_variance_amount) AS max_absolute_variance_amount,
    SUM(CASE WHEN reconciliation_review_required_flag = 1 THEN 1 ELSE 0 END)
        AS review_required_category_count
FROM dbo.vw_source_reconciliation_summary
GROUP BY
    reporting_period;
GO

SELECT
    'Source reconciliation review focus' AS demo_area,
    reporting_period,
    reconciliation_run_name,
    reconciliation_category,
    run_status,
    reconciliation_check_count,
    passed_check_count,
    review_check_count,
    total_absolute_variance_amount,
    max_absolute_variance_amount,
    reconciliation_review_required_flag
FROM dbo.vw_source_reconciliation_summary
WHERE reconciliation_review_required_flag = 1
ORDER BY
    total_absolute_variance_amount DESC,
    max_absolute_variance_amount DESC;
GO


/*
    7. FOI privacy and release-control story.

    Interview use:
    - show that the same curated layer can support external disclosure safely;
    - prove that small-count groups are suppressed before release;
    - separate technical de-identification success from business release approval.
*/

SELECT
    'FOI de-identification headline' AS demo_area,
    COUNT(*) AS grouped_row_count,
    SUM(CASE WHEN suppression_applied_flag = 1 THEN 1 ELSE 0 END)
        AS suppressed_group_count,
    SUM(CASE WHEN suppression_applied_flag = 0 THEN 1 ELSE 0 END)
        AS unsuppressed_group_count,
    SUM(CASE
            WHEN suppression_applied_flag = 1
             AND (
                    claim_count IS NOT NULL
                 OR lost_time_claim_count IS NOT NULL
                 OR total_days_lost IS NOT NULL
                 OR total_payment_amount IS NOT NULL
                 OR total_recovery_amount IS NOT NULL
                 OR total_gst_amount IS NOT NULL
                 OR total_net_payment_amount IS NOT NULL
                 OR total_claim_cost_amount IS NOT NULL
                 OR claim_classification_review_count IS NOT NULL
             )
            THEN 1
            ELSE 0
        END) AS suppressed_group_exposure_count,
    CASE
        WHEN SUM(CASE
                    WHEN suppression_applied_flag = 1
                     AND (
                            claim_count IS NOT NULL
                         OR lost_time_claim_count IS NOT NULL
                         OR total_days_lost IS NOT NULL
                         OR total_payment_amount IS NOT NULL
                         OR total_recovery_amount IS NOT NULL
                         OR total_gst_amount IS NOT NULL
                         OR total_net_payment_amount IS NOT NULL
                         OR total_claim_cost_amount IS NOT NULL
                         OR claim_classification_review_count IS NOT NULL
                     )
                    THEN 1
                    ELSE 0
                 END) = 0
        THEN 'Technical extract pass'
        ELSE 'Technical extract requires review'
    END AS technical_extract_status
FROM dbo.vw_foi_extract_deidentified;
GO

SELECT
    'FOI request release controls' AS demo_area,
    request_type_reporting,
    request_group,
    request_status_reporting,
    COUNT(*) AS foi_request_count,
    SUM(CASE WHEN personal_information_requested_flag = 1 THEN 1 ELSE 0 END)
        AS personal_information_requested_count,
    SUM(CASE WHEN disclosure_review_required_flag = 1 THEN 1 ELSE 0 END)
        AS disclosure_review_required_count,
    SUM(CASE WHEN approved_for_release_flag = 1 THEN 1 ELSE 0 END)
        AS approved_for_release_count,
    SUM(CASE WHEN disclosure_control_issue_flag = 1 THEN 1 ELSE 0 END)
        AS disclosure_control_issue_count,
    SUM(CASE WHEN classification_review_required_flag = 1 THEN 1 ELSE 0 END)
        AS classification_review_required_count
FROM int.reporting_requests
WHERE foi_style_request_flag = 1
GROUP BY
    request_type_reporting,
    request_group,
    request_status_reporting
ORDER BY
    request_type_reporting,
    request_group,
    request_status_reporting;
GO

SELECT TOP 20
    'Safe FOI extract preview' AS demo_area,
    reporting_period,
    agency_key,
    business_unit_key,
    claim_type_group,
    claim_status_group,
    liability_status_group,
    injury_type_group,
    psychological_physical_group,
    claim_count,
    lost_time_claim_count,
    total_days_lost,
    total_claim_cost_amount,
    claim_classification_review_count,
    suppression_applied_flag,
    disclosure_caveat
FROM dbo.vw_foi_extract_deidentified
ORDER BY
    suppression_applied_flag DESC,
    agency_key,
    business_unit_key,
    claim_type_group,
    claim_status_group,
    injury_type_group;
GO


/*
    8. Interview wrap-up: what this project demonstrates.

    Interview use:
    - use this as the closing talking-point table;
    - summarise the project as an end-to-end reporting build, not just a set
      of SQL queries;
    - connect technical work to business value, controls, and dashboard use.
*/

SELECT
    1 AS talking_point_order,
    'End-to-end reporting pipeline' AS demonstration_area,
    'Raw, staging, integration, mart, curated view, and reporting query layers were built separately.' AS what_it_shows,
    'Shows data engineering discipline, traceability, and maintainable reporting design.' AS interview_message

UNION ALL

SELECT
    2,
    'Reusable curated views',
    'Excel, Power BI, FOI, validation, and interview queries all read from curated views.',
    'The reporting layer avoids duplicated business logic and supports multiple consumers.'

UNION ALL

SELECT
    3,
    'Financial reporting controls',
    'Financial statements, claims expense notes, budget variance, and reconciliation outputs are linked.',
    'Shows that financial reporting is supported by both statement outputs and control checks.'

UNION ALL

SELECT
    4,
    'Operational claims analytics',
    'Claims, lost-time claims, serious incidents, days lost, RTW outcomes, and high-cost claims are summarised.',
    'Shows the ability to turn operational records into executive KPIs and drill-down analysis.'

UNION ALL

SELECT
    5,
    'Governance and data quality',
    'Load audit, data quality checks, reporting obligations, and reconciliation reviews are surfaced.',
    'Shows that the project treats data quality and compliance as first-class reporting outputs.'

UNION ALL

SELECT
    6,
    'Privacy-safe disclosure',
    'The FOI extract applies small-count suppression and separates technical extract status from release approval.',
    'Shows practical privacy awareness and controlled external disclosure design.'

UNION ALL

SELECT
    7,
    'Power BI and Excel readiness',
    'Power BI can connect directly to analytic views while Excel packs use finance-focused extracts.',
    'Shows that the same SQL foundation can support dashboards, spreadsheets, and audit validation.'

UNION ALL

SELECT
    8,
    'Interview narrative',
    'The project can be explained through business questions: what happened, where are the risks, and what needs review.',
    'Positions the work as decision support, not only database development.'
ORDER BY
    talking_point_order;
GO
