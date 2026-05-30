USE WorkersCompReporting;
GO

/*
    Assign one load batch to all controlled raw tables for a reporting period.

    Run this after the raw tables have been populated from the date-stamped
    flat-file import tables.
*/

DECLARE @reporting_period NVARCHAR(20) = '2025-06';
DECLARE @extract_date DATE = '2025-07-03';
DECLARE @reporting_period_token NVARCHAR(10) = REPLACE(@reporting_period, '-', '');
DECLARE @extract_date_token NVARCHAR(10) = FORMAT(@extract_date, 'yyyyMMdd');
DECLARE @batch_name NVARCHAR(200) = CONCAT(@reporting_period, ' raw extract load');
DECLARE @load_batch_id INT;

IF NOT EXISTS (
    SELECT 1
    FROM dq.load_batch
    WHERE batch_name = @batch_name
)
BEGIN
    INSERT INTO dq.load_batch (
        batch_name,
        reporting_period,
        extract_date,
        load_status,
        loaded_by,
        notes
    )
    VALUES (
        @batch_name,
        @reporting_period,
        @extract_date,
        'Loaded',
        SUSER_SNAME(),
        CONCAT(
            'Raw CSV load from SharePoint-landed synthetic Excel extracts with controlled data quality defects. ',
            'Reporting period token: ',
            @reporting_period_token,
            '; extract date token: ',
            @extract_date_token,
            '.'
        )
    );
END;

SELECT @load_batch_id = MAX(load_batch_id)
FROM dq.load_batch
WHERE batch_name = @batch_name;

UPDATE raw.agencies_workplaces_reference SET load_batch_id = @load_batch_id WHERE load_batch_id IS NULL;
UPDATE raw.worker_reference SET load_batch_id = @load_batch_id WHERE load_batch_id IS NULL;
UPDATE raw.hr_fte_reference SET load_batch_id = @load_batch_id WHERE load_batch_id IS NULL;

UPDATE raw.incident_extract SET load_batch_id = @load_batch_id WHERE load_batch_id IS NULL;
UPDATE raw.claims_extract SET load_batch_id = @load_batch_id WHERE load_batch_id IS NULL;
UPDATE raw.claim_status_history SET load_batch_id = @load_batch_id WHERE load_batch_id IS NULL;
UPDATE raw.injury_management_cases SET load_batch_id = @load_batch_id WHERE load_batch_id IS NULL;
UPDATE raw.claim_payments SET load_batch_id = @load_batch_id WHERE load_batch_id IS NULL;

UPDATE raw.general_ledger SET load_batch_id = @load_batch_id WHERE load_batch_id IS NULL;
UPDATE raw.investment_income SET load_batch_id = @load_batch_id WHERE load_batch_id IS NULL;
UPDATE raw.budget_extract SET load_batch_id = @load_batch_id WHERE load_batch_id IS NULL;
UPDATE raw.claim_liability_valuation SET load_batch_id = @load_batch_id WHERE load_batch_id IS NULL;

UPDATE raw.conformance_assessments SET load_batch_id = @load_batch_id WHERE load_batch_id IS NULL;
UPDATE raw.reporting_requests SET load_batch_id = @load_batch_id WHERE load_batch_id IS NULL;
UPDATE raw.reporting_obligations SET load_batch_id = @load_batch_id WHERE load_batch_id IS NULL;
GO

SELECT 'raw.agencies_workplaces_reference' AS table_name, COUNT(*) AS null_load_batch_rows FROM raw.agencies_workplaces_reference WHERE load_batch_id IS NULL
UNION ALL SELECT 'raw.worker_reference', COUNT(*) FROM raw.worker_reference WHERE load_batch_id IS NULL
UNION ALL SELECT 'raw.hr_fte_reference', COUNT(*) FROM raw.hr_fte_reference WHERE load_batch_id IS NULL
UNION ALL SELECT 'raw.incident_extract', COUNT(*) FROM raw.incident_extract WHERE load_batch_id IS NULL
UNION ALL SELECT 'raw.claims_extract', COUNT(*) FROM raw.claims_extract WHERE load_batch_id IS NULL
UNION ALL SELECT 'raw.claim_status_history', COUNT(*) FROM raw.claim_status_history WHERE load_batch_id IS NULL
UNION ALL SELECT 'raw.injury_management_cases', COUNT(*) FROM raw.injury_management_cases WHERE load_batch_id IS NULL
UNION ALL SELECT 'raw.claim_payments', COUNT(*) FROM raw.claim_payments WHERE load_batch_id IS NULL
UNION ALL SELECT 'raw.general_ledger', COUNT(*) FROM raw.general_ledger WHERE load_batch_id IS NULL
UNION ALL SELECT 'raw.investment_income', COUNT(*) FROM raw.investment_income WHERE load_batch_id IS NULL
UNION ALL SELECT 'raw.budget_extract', COUNT(*) FROM raw.budget_extract WHERE load_batch_id IS NULL
UNION ALL SELECT 'raw.claim_liability_valuation', COUNT(*) FROM raw.claim_liability_valuation WHERE load_batch_id IS NULL
UNION ALL SELECT 'raw.conformance_assessments', COUNT(*) FROM raw.conformance_assessments WHERE load_batch_id IS NULL
UNION ALL SELECT 'raw.reporting_requests', COUNT(*) FROM raw.reporting_requests WHERE load_batch_id IS NULL
UNION ALL SELECT 'raw.reporting_obligations', COUNT(*) FROM raw.reporting_obligations WHERE load_batch_id IS NULL;
GO
