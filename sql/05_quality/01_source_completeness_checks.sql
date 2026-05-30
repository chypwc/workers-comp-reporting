USE WorkersCompReporting;
GO

/*
    Source completeness checks.

    This script compares file-level audit row counts with the actual row counts
    in the controlled raw tables. It confirms that the SharePoint-landed source
    files, flat-file imports, and controlled raw tables reconcile at the file
    level before staging and reporting begin.
*/


DECLARE @reporting_period NVARCHAR(20) = '2025-06';
DECLARE @extract_date DATE = '2025-07-03';
DECLARE @batch_name NVARCHAR(200) = CONCAT(@reporting_period, ' raw extract load');
DECLARE @load_batch_id INT;

SELECT @load_batch_id = MAX(load_batch_id)
FROM dq.load_batch
WHERE batch_name = @batch_name;

IF @load_batch_id IS NULL
BEGIN
    THROW 50001, 'Load batch not found. Run raw load audit scripts first.', 1;
END;


DECLARE @check_run_id INT;

INSERT INTO dq.data_quality_check_run (
    load_batch_id,
    check_run_name,
    check_run_status,
    notes
)
VALUES (
    @load_batch_id,
    CONCAT(@reporting_period, ' source completeness checks'),
    'Started',
    'Stores source completeness results for the controlled synthetic raw extract load.'
);

SET @check_run_id = SCOPE_IDENTITY();


WITH actual_counts AS (
    SELECT 'agencies_workplaces_reference' AS target_table_name, COUNT(*) AS actual_row_count FROM raw.agencies_workplaces_reference
    UNION ALL SELECT 'worker_reference', COUNT(*) FROM raw.worker_reference
    UNION ALL SELECT 'hr_fte_reference', COUNT(*) FROM raw.hr_fte_reference
    UNION ALL SELECT 'incident_extract', COUNT(*) FROM raw.incident_extract
    UNION ALL SELECT 'claims_extract', COUNT(*) FROM raw.claims_extract
    UNION ALL SELECT 'claim_status_history', COUNT(*) FROM raw.claim_status_history
    UNION ALL SELECT 'injury_management_cases', COUNT(*) FROM raw.injury_management_cases
    UNION ALL SELECT 'claim_payments', COUNT(*) FROM raw.claim_payments
    UNION ALL SELECT 'general_ledger', COUNT(*) FROM raw.general_ledger
    UNION ALL SELECT 'investment_income', COUNT(*) FROM raw.investment_income
    UNION ALL SELECT 'budget_extract', COUNT(*) FROM raw.budget_extract
    UNION ALL SELECT 'claim_liability_valuation', COUNT(*) FROM raw.claim_liability_valuation
    UNION ALL SELECT 'conformance_assessments', COUNT(*) FROM raw.conformance_assessments
    UNION ALL SELECT 'reporting_requests', COUNT(*) FROM raw.reporting_requests
    UNION ALL SELECT 'reporting_obligations', COUNT(*) FROM raw.reporting_obligations
),
completeness_results AS (
    SELECT
        CONCAT('DQ-CMP-RAW-', UPPER(a.target_table_name)) AS check_id,
        CONCAT('Raw row count completeness - ', a.target_table_name) AS check_name,
        a.target_table_name,
        CASE
            WHEN a.loaded_row_count = c.actual_row_count
             AND a.source_row_count = c.actual_row_count
             AND a.rejected_row_count = 0
                THEN 0
            ELSE
                ABS(ISNULL(a.loaded_row_count, 0) - ISNULL(c.actual_row_count, 0))
                + ABS(ISNULL(a.source_row_count, 0) - ISNULL(c.actual_row_count, 0))
                + ISNULL(a.rejected_row_count, 0)
        END AS failed_record_count,
        CASE
            WHEN a.loaded_row_count = c.actual_row_count
             AND a.source_row_count = c.actual_row_count
             AND a.rejected_row_count = 0
                THEN 'Pass'
            ELSE 'Review'
        END AS check_status
    FROM dq.load_file_audit AS a
    INNER JOIN actual_counts AS c
        ON a.target_table_name = c.target_table_name
    WHERE a.load_batch_id = @load_batch_id
)
INSERT INTO dq.data_quality_check_result (
    check_run_id,
    load_batch_id,
    check_id,
    check_name,
    check_category,
    source_schema_name,
    source_table_name,
    severity,
    failed_record_count,
    check_status,
    expected_result,
    business_impact,
    recommended_action
)
SELECT
    @check_run_id,
    @load_batch_id,
    check_id,
    check_name,
    'Source completeness',
    'raw',
    target_table_name,
    'High',
    failed_record_count,
    check_status,
    'Expected Pass',
    'Incomplete source loading can affect staging, reconciliation, and reporting reliability.',
    CASE
        WHEN check_status = 'Pass' THEN 'No action required.'
        ELSE 'Review source file audit, raw row count, rejected rows, and load process.'
    END
FROM completeness_results;


WITH null_batch_counts AS (
    SELECT 'agencies_workplaces_reference' AS target_table_name, COUNT(*) AS null_load_batch_rows FROM raw.agencies_workplaces_reference WHERE load_batch_id IS NULL
    UNION ALL SELECT 'worker_reference', COUNT(*) FROM raw.worker_reference WHERE load_batch_id IS NULL
    UNION ALL SELECT 'hr_fte_reference', COUNT(*) FROM raw.hr_fte_reference WHERE load_batch_id IS NULL
    UNION ALL SELECT 'incident_extract', COUNT(*) FROM raw.incident_extract WHERE load_batch_id IS NULL
    UNION ALL SELECT 'claims_extract', COUNT(*) FROM raw.claims_extract WHERE load_batch_id IS NULL
    UNION ALL SELECT 'claim_status_history', COUNT(*) FROM raw.claim_status_history WHERE load_batch_id IS NULL
    UNION ALL SELECT 'injury_management_cases', COUNT(*) FROM raw.injury_management_cases WHERE load_batch_id IS NULL
    UNION ALL SELECT 'claim_payments', COUNT(*) FROM raw.claim_payments WHERE load_batch_id IS NULL
    UNION ALL SELECT 'general_ledger', COUNT(*) FROM raw.general_ledger WHERE load_batch_id IS NULL
    UNION ALL SELECT 'investment_income', COUNT(*) FROM raw.investment_income WHERE load_batch_id IS NULL
    UNION ALL SELECT 'budget_extract', COUNT(*) FROM raw.budget_extract WHERE load_batch_id IS NULL
    UNION ALL SELECT 'claim_liability_valuation', COUNT(*) FROM raw.claim_liability_valuation WHERE load_batch_id IS NULL
    UNION ALL SELECT 'conformance_assessments', COUNT(*) FROM raw.conformance_assessments WHERE load_batch_id IS NULL
    UNION ALL SELECT 'reporting_requests', COUNT(*) FROM raw.reporting_requests WHERE load_batch_id IS NULL
    UNION ALL SELECT 'reporting_obligations', COUNT(*) FROM raw.reporting_obligations WHERE load_batch_id IS NULL
)
INSERT INTO dq.data_quality_check_result (
    check_run_id,
    load_batch_id,
    check_id,
    check_name,
    check_category,
    source_schema_name,
    source_table_name,
    severity,
    failed_record_count,
    check_status,
    expected_result,
    business_impact,
    recommended_action
)
SELECT
    @check_run_id,
    @load_batch_id,
    CONCAT('DQ-BATCH-RAW-', UPPER(target_table_name)),
    CONCAT('Raw load batch assigned - ', target_table_name),
    'Source completeness',
    'raw',
    target_table_name,
    'High',
    null_load_batch_rows,
    CASE
        WHEN null_load_batch_rows = 0 THEN 'Pass'
        ELSE 'Review'
    END,
    'Expected Pass',
    'Rows without a load batch cannot be reliably traced to a source extract load.',
    CASE
        WHEN null_load_batch_rows = 0 THEN 'No action required.'
        ELSE 'Run or review the raw load batch assignment script.'
    END
FROM null_batch_counts;



UPDATE dq.data_quality_check_run
SET check_run_status = 'Completed'
WHERE check_run_id = @check_run_id;


SELECT
    check_id,
    check_name,
    source_schema_name,
    source_table_name,
    severity,
    failed_record_count,
    check_status,
    expected_result
FROM dq.data_quality_check_result
WHERE check_run_id = @check_run_id
ORDER BY
    check_category,
    source_table_name,
    check_id;
GO

