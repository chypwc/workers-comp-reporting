USE WorkersCompReporting;
GO

/*
    Latest quality check detail.

    Purpose:
    - show all latest stored quality checks, including both Pass and Review results;
    - exclude older test runs;
    - support Excel validation exports and Power BI data quality monitoring.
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
    r.check_id,
    r.check_name,
    r.source_schema_name,
    r.source_table_name,
    r.severity,
    r.failed_record_count,
    r.check_status,
    r.expected_result,
    r.business_impact,
    r.recommended_action
FROM dq.data_quality_check_result AS r
INNER JOIN dq.data_quality_check_run AS cr
    ON r.check_run_id = cr.check_run_id
INNER JOIN latest_runs AS lr
    ON cr.check_run_id = lr.latest_check_run_id
ORDER BY
    r.check_category,
    r.check_status DESC,
    r.severity DESC,
    r.check_id;
GO
