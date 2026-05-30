USE WorkersCompReporting;
GO

/*
    Latest quality review findings.

    Purpose:
    - show only the latest stored quality check results that require review;
    - exclude older test runs;
    - provide a clean issue list for Excel validation outputs, SharePoint load logs,
      Power BI data quality monitoring, and stakeholder caveats.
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
WHERE r.check_status = 'Review'
ORDER BY
    r.check_category,
    r.severity DESC,
    r.check_id;
GO
