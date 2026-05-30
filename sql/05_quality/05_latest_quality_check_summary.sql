USE WorkersCompReporting;
GO

/*
    Latest quality check summary.

    Purpose:
    - summarise the latest stored data quality check run for each check type;
    - remove earlier test runs from the operational quality summary;
    - provide a reusable result for Excel export, SharePoint load logs, and Power BI monitoring.
*/

WITH latest_runs AS (
    SELECT
        check_run_name,
        MAX(check_run_id) AS latest_check_run_id
    FROM dq.data_quality_check_run
    GROUP BY check_run_name
)
SELECT
    r.check_run_id,
    cr.check_run_name,
    cr.check_run_started_at,
    cr.check_run_status,
    r.check_category,
    r.check_status,
    COUNT(*) AS check_count,
    SUM(r.failed_record_count) AS total_failed_or_review_record_count
FROM dq.data_quality_check_result AS r
INNER JOIN dq.data_quality_check_run AS cr
    ON r.check_run_id = cr.check_run_id
INNER JOIN latest_runs AS lr
    ON cr.check_run_id = lr.latest_check_run_id
GROUP BY
    r.check_run_id,
    cr.check_run_name,
    cr.check_run_started_at,
    cr.check_run_status,
    r.check_category,
    r.check_status
ORDER BY
    r.check_run_id,
    r.check_category,
    r.check_status;
GO
