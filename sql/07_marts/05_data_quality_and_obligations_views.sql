USE WorkersCompReporting;
GO

/*
    Data quality, reconciliation, and reporting obligation views.

    Purpose:
    - create curated monitoring views for load audit, data quality checks,
      source reconciliation, and reporting obligations;
    - support the Power BI Data Quality and Reporting Obligations page;
    - provide portfolio evidence that source files, quality checks,
      reconciliations, and reporting obligations are monitored;
    - keep review statuses and recommended actions visible.

    Main sources:
    - dq.load_batch;
    - dq.load_file_audit;
    - dq.data_quality_check_run;
    - dq.data_quality_check_result;
    - recon.reconciliation_run;
    - recon.reconciliation_result;
    - int.reporting_obligations;
    - int.reporting_requests.

    Important:
    - these views are monitoring and governance outputs;
    - they should not expose worker, claim, or employee identifiers;
    - review-required results should remain visible, not be hidden.
*/


CREATE OR ALTER VIEW dbo.vw_load_audit_summary AS
SELECT
    b.reporting_period,
    b.extract_date,
    b.load_batch_id,
    b.batch_name,
    b.load_status AS batch_load_status,
    b.load_started_at,
    b.load_completed_at,

    f.load_file_audit_id,
    f.source_file_name,
    f.source_sheet_name,
    f.source_system,
    f.extract_type,
    f.target_schema_name,
    f.target_table_name,

    f.source_row_count,
    f.loaded_row_count,
    f.rejected_row_count,
    ISNULL(f.loaded_row_count, 0) - ISNULL(f.source_row_count, 0)
        AS loaded_minus_source_row_count,

    f.load_status AS file_load_status,
    f.loaded_at,
    f.notes,

    CASE
        WHEN ISNULL(f.rejected_row_count, 0) > 0 THEN 1
        WHEN ISNULL(f.loaded_row_count, 0) <> ISNULL(f.source_row_count, 0) THEN 1
        WHEN f.load_status NOT IN ('Loaded', 'Loaded With Expected Quality Findings') THEN 1
        ELSE 0
    END AS load_review_required_flag
FROM dq.load_file_audit AS f
INNER JOIN dq.load_batch AS b
    ON f.load_batch_id = b.load_batch_id;
GO



CREATE OR ALTER VIEW dbo.vw_data_quality_summary AS
WITH latest_runs AS (
    SELECT
        check_run_name,
        MAX(check_run_id) AS latest_check_run_id
    FROM dq.data_quality_check_run
    GROUP BY
        check_run_name
)
SELECT
    r.load_batch_id,
    cr.check_run_id,
    cr.check_run_name,
    cr.check_run_started_at,
    cr.check_run_status,

    r.check_category,
    r.check_status,
    r.expected_result,

    COUNT(*) AS check_count,
    SUM(r.failed_record_count) AS total_failed_or_review_record_count,

    SUM(CASE
            WHEN r.check_status = 'Review' THEN 1
            ELSE 0
        END) AS review_check_count,

    SUM(CASE
            WHEN r.check_status = 'Review'
             AND r.expected_result = 'Expected Review'
            THEN 1
            ELSE 0
        END) AS expected_review_check_count,

    SUM(CASE
            WHEN r.check_status = 'Review'
             AND r.expected_result <> 'Expected Review'
            THEN 1
            ELSE 0
        END) AS unexpected_review_check_count,

    SUM(CASE
            WHEN r.check_status = 'Review'
             AND r.expected_result = 'Expected Review'
            THEN r.failed_record_count
            ELSE 0
        END) AS expected_review_record_count,

    SUM(CASE
            WHEN r.check_status = 'Review'
             AND r.expected_result <> 'Expected Review'
            THEN r.failed_record_count
            ELSE 0
        END) AS unexpected_review_record_count,

    CASE
        WHEN SUM(CASE
                    WHEN r.check_status = 'Review' THEN 1
                    ELSE 0
                 END) > 0
        THEN 1
        ELSE 0
    END AS quality_review_required_flag
FROM dq.data_quality_check_result AS r
INNER JOIN dq.data_quality_check_run AS cr
    ON r.check_run_id = cr.check_run_id
INNER JOIN latest_runs AS lr
    ON cr.check_run_id = lr.latest_check_run_id
GROUP BY
    r.load_batch_id,
    cr.check_run_id,
    cr.check_run_name,
    cr.check_run_started_at,
    cr.check_run_status,
    r.check_category,
    r.check_status,
    r.expected_result;
GO



CREATE OR ALTER VIEW dbo.vw_source_reconciliation_summary AS
WITH latest_reconciliation_runs AS (
    SELECT
        reporting_period,
        reconciliation_category,
        MAX(reconciliation_run_id) AS latest_reconciliation_run_id
    FROM recon.reconciliation_run
    GROUP BY
        reporting_period,
        reconciliation_category
)
SELECT
    rr.reporting_period,
    rr.load_batch_id,
    rr.reconciliation_run_id,
    rr.reconciliation_run_name,
    rr.reconciliation_category,
    rr.run_status,
    rr.run_started_at,
    rr.run_completed_at,

    COUNT(*) AS reconciliation_check_count,

    SUM(CASE
            WHEN r.reconciliation_status = 'Pass' THEN 1
            ELSE 0
        END) AS passed_check_count,

    SUM(CASE
            WHEN r.reconciliation_status = 'Review' THEN 1
            ELSE 0
        END) AS review_check_count,

    SUM(ABS(ISNULL(r.variance_amount, 0))) AS total_absolute_variance_amount,

    MAX(ABS(ISNULL(r.variance_amount, 0))) AS max_absolute_variance_amount,

    CASE
        WHEN SUM(CASE WHEN r.reconciliation_status = 'Review' THEN 1 ELSE 0 END) > 0
            THEN 1
        ELSE 0
    END AS reconciliation_review_required_flag
FROM latest_reconciliation_runs AS lrr
INNER JOIN recon.reconciliation_run AS rr
    ON rr.reconciliation_run_id = lrr.latest_reconciliation_run_id
INNER JOIN recon.reconciliation_result AS r
    ON r.reconciliation_run_id = rr.reconciliation_run_id
GROUP BY
    rr.reporting_period,
    rr.load_batch_id,
    rr.reconciliation_run_id,
    rr.reconciliation_run_name,
    rr.reconciliation_category,
    rr.run_status,
    rr.run_started_at,
    rr.run_completed_at;
GO




CREATE OR ALTER VIEW dbo.vw_reporting_obligation_status AS
SELECT
    reporting_period,
    obligation_group,
    obligation_type_reporting,
    submission_status_reporting,
    approval_required_flag,
    approval_status_raw,

    COUNT(*) AS obligation_count,

    SUM(CASE
            WHEN submitted_flag = 1 THEN 1
            ELSE 0
        END) AS submitted_count,

    SUM(CASE
            WHEN submitted_on_time_flag = 1 THEN 1
            ELSE 0
        END) AS submitted_on_time_count,

    SUM(CASE
            WHEN overdue_flag = 1 THEN 1
            ELSE 0
        END) AS overdue_count,

    SUM(CASE
            WHEN approval_required_flag = 1 THEN 1
            ELSE 0
        END) AS approval_required_count,

    SUM(CASE
            WHEN approved_flag = 1 THEN 1
            ELSE 0
        END) AS approved_count,

    SUM(CASE
            WHEN approval_control_issue_flag = 1 THEN 1
            ELSE 0
        END) AS approval_control_issue_count,

    SUM(CASE
            WHEN classification_review_required_flag = 1 THEN 1
            ELSE 0
        END) AS classification_review_required_count,

    CASE
        WHEN SUM(CASE
                    WHEN overdue_flag = 1
                      OR approval_control_issue_flag = 1
                      OR classification_review_required_flag = 1
                    THEN 1
                    ELSE 0
                 END) > 0
            THEN 1
        ELSE 0
    END AS obligation_review_required_flag
FROM int.reporting_obligations
GROUP BY
    reporting_period,
    obligation_group,
    obligation_type_reporting,
    submission_status_reporting,
    approval_required_flag,
    approval_status_raw;
GO



/*
    Validate data quality, reconciliation, and reporting obligation views.

    Purpose:
    - confirm each monitoring view returns expected records;
    - separate expected review records from unexpected review records;
    - support clearer dashboard wording for privacy and synthetic control scenarios.
*/

SELECT
    'vw_load_audit_summary' AS validation_area,
    COUNT(*) AS row_count,
    SUM(source_row_count) AS total_source_row_count,
    SUM(loaded_row_count) AS total_loaded_row_count,
    SUM(rejected_row_count) AS total_rejected_row_count,
    NULL AS total_issue_or_item_count,
    NULL AS expected_review_record_count,
    NULL AS unexpected_review_record_count,
    SUM(load_review_required_flag) AS review_required_row_count
FROM dbo.vw_load_audit_summary

UNION ALL

SELECT
    'vw_data_quality_summary',
    COUNT(*) AS row_count,
    NULL AS total_source_row_count,
    NULL AS total_loaded_row_count,
    NULL AS total_rejected_row_count,
    SUM(total_failed_or_review_record_count) AS total_issue_or_item_count,
    SUM(expected_review_record_count) AS expected_review_record_count,
    SUM(unexpected_review_record_count) AS unexpected_review_record_count,
    SUM(quality_review_required_flag) AS review_required_row_count
FROM dbo.vw_data_quality_summary

UNION ALL

SELECT
    'vw_source_reconciliation_summary',
    COUNT(*) AS row_count,
    NULL AS total_source_row_count,
    NULL AS total_loaded_row_count,
    NULL AS total_rejected_row_count,
    NULL AS total_issue_or_item_count,
    NULL AS expected_review_record_count,
    NULL AS unexpected_review_record_count,
    SUM(reconciliation_review_required_flag) AS review_required_row_count
FROM dbo.vw_source_reconciliation_summary

UNION ALL

SELECT
    'vw_reporting_obligation_status',
    COUNT(*) AS row_count,
    NULL AS total_source_row_count,
    NULL AS total_loaded_row_count,
    NULL AS total_rejected_row_count,
    SUM(obligation_count) AS total_issue_or_item_count,
    NULL AS expected_review_record_count,
    NULL AS unexpected_review_record_count,
    SUM(obligation_review_required_flag) AS review_required_row_count
FROM dbo.vw_reporting_obligation_status;
GO


/*
    Review-required detail checks with expected/unexpected DQ split.

    Purpose:
    - list grouped rows that need review;
    - show whether data quality review counts are expected or unexpected;
    - support clearer dashboard drill-through and stakeholder explanation.
*/

SELECT
    'Data Quality' AS review_area,
    check_run_name AS review_source,
    check_category AS review_group,
    check_status AS review_status,
    total_failed_or_review_record_count AS issue_or_item_count,
    expected_review_record_count,
    unexpected_review_record_count,
    quality_review_required_flag AS review_required_flag
FROM dbo.vw_data_quality_summary
WHERE quality_review_required_flag = 1

UNION ALL

SELECT
    'Source Reconciliation' AS review_area,
    reconciliation_run_name AS review_source,
    reconciliation_category AS review_group,
    run_status AS review_status,
    review_check_count AS issue_or_item_count,
    NULL AS expected_review_record_count,
    NULL AS unexpected_review_record_count,
    reconciliation_review_required_flag AS review_required_flag
FROM dbo.vw_source_reconciliation_summary
WHERE reconciliation_review_required_flag = 1

UNION ALL

SELECT
    'Reporting Obligations' AS review_area,
    obligation_type_reporting AS review_source,
    obligation_group AS review_group,
    submission_status_reporting AS review_status,
    obligation_count AS issue_or_item_count,
    NULL AS expected_review_record_count,
    NULL AS unexpected_review_record_count,
    obligation_review_required_flag AS review_required_flag
FROM dbo.vw_reporting_obligation_status
WHERE obligation_review_required_flag = 1
ORDER BY
    review_area,
    review_group,
    review_source;
GO
