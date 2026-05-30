USE WorkersCompReporting;
GO

/*
    Key and relationship checks.

    These checks validate uniqueness of source identifiers and core links
    between extracts. Some Review results are expected because the synthetic
    raw extracts include controlled hard data quality defects.
*/

DECLARE @reporting_period NVARCHAR(20) = '2025-06';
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
    CONCAT(@reporting_period, ' key and relationship checks'),
    'Started',
    'Stores uniqueness, key relationship, and reference mapping check results.'
);

SET @check_run_id = SCOPE_IDENTITY();


WITH check_results AS (
    SELECT
        'DQ-DUP-REF-001' AS check_id,
        'Agency/workplace source code uniqueness' AS check_name,
        'raw.agencies_workplaces_reference' AS source_table,
        COUNT(*) - COUNT(DISTINCT workplace_source_code) AS failed_record_count,
        'High' AS severity,
        'Expected Pass' AS expected_result
    FROM raw.agencies_workplaces_reference
    WHERE load_batch_id = @load_batch_id

    UNION ALL
    SELECT
        'DQ-DUP-REF-002',
        'Worker source ID uniqueness',
        'raw.worker_reference',
        COUNT(*) - COUNT(DISTINCT source_worker_id),
        'High',
        'Expected Pass'
    FROM raw.worker_reference
    WHERE load_batch_id = @load_batch_id

    UNION ALL
    SELECT
        'DQ-DUP-REF-003',
        'HR/FTE source ID uniqueness',
        'raw.hr_fte_reference',
        COUNT(*) - COUNT(DISTINCT source_fte_id),
        'High',
        'Expected Pass'
    FROM raw.hr_fte_reference
    WHERE load_batch_id = @load_batch_id

    UNION ALL
    SELECT
        'DQ-DUP-OPS-001',
        'Incident source ID uniqueness',
        'raw.incident_extract',
        COUNT(*) - COUNT(DISTINCT source_incident_id),
        'High',
        'Expected Pass'
    FROM raw.incident_extract
    WHERE load_batch_id = @load_batch_id

    UNION ALL
    SELECT
        'DQ-DUP-OPS-002',
        'Claim source ID uniqueness',
        'raw.claims_extract',
        COUNT(*) - COUNT(DISTINCT source_claim_id),
        'High',
        'Expected Pass'
    FROM raw.claims_extract
    WHERE load_batch_id = @load_batch_id

    UNION ALL
    SELECT
        'DQ-DUP-OPS-003',
        'Claim payment source ID uniqueness',
        'raw.claim_payments',
        COUNT(*) - COUNT(DISTINCT source_payment_id),
        'High',
        'Expected Review'
    FROM raw.claim_payments
    WHERE load_batch_id = @load_batch_id

    UNION ALL
    SELECT
        'DQ-DUP-FIN-001',
        'General ledger source ID uniqueness',
        'raw.general_ledger',
        COUNT(*) - COUNT(DISTINCT source_gl_id),
        'High',
        'Expected Pass'
    FROM raw.general_ledger
    WHERE load_batch_id = @load_batch_id

    UNION ALL
    SELECT
        'DQ-REL-001',
        'Incident worker IDs must exist in worker reference',
        'raw.incident_extract',
        COUNT(*),
        'High',
        'Expected Pass'
    FROM raw.incident_extract AS i
    LEFT JOIN raw.worker_reference AS w
        ON i.source_worker_id = w.source_worker_id
        AND w.load_batch_id = @load_batch_id
    WHERE i.load_batch_id = @load_batch_id
      AND w.source_worker_id IS NULL

    UNION ALL
    SELECT
        'DQ-REL-002',
        'Claim incident IDs must exist in incident extract',
        'raw.claims_extract',
        COUNT(*),
        'High',
        'Expected Pass'
    FROM raw.claims_extract AS c
    LEFT JOIN raw.incident_extract AS i
        ON c.source_incident_id = i.source_incident_id
        AND i.load_batch_id = @load_batch_id
    WHERE c.load_batch_id = @load_batch_id
      AND i.source_incident_id IS NULL

    UNION ALL
    SELECT
        'DQ-REL-003',
        'Claim worker IDs must match linked incident worker IDs',
        'raw.claims_extract',
        COUNT(*),
        'High',
        'Expected Pass'
    FROM raw.claims_extract AS c
    INNER JOIN raw.incident_extract AS i
        ON c.source_incident_id = i.source_incident_id
        AND i.load_batch_id = @load_batch_id
    WHERE c.load_batch_id = @load_batch_id
      AND c.source_worker_id <> i.source_worker_id

    UNION ALL
    SELECT
        'DQ-REL-004',
        'Payment claim IDs must exist in claims extract',
        'raw.claim_payments',
        COUNT(*),
        'High',
        'Expected Pass'
    FROM raw.claim_payments AS p
    LEFT JOIN raw.claims_extract AS c
        ON p.source_claim_id = c.source_claim_id
        AND c.load_batch_id = @load_batch_id
    WHERE p.load_batch_id = @load_batch_id
      AND c.source_claim_id IS NULL

    UNION ALL
    SELECT
        'DQ-REL-005',
        'Injury management claim IDs must exist in claims extract',
        'raw.injury_management_cases',
        COUNT(*),
        'High',
        'Expected Pass'
    FROM raw.injury_management_cases AS im
    LEFT JOIN raw.claims_extract AS c
        ON im.source_claim_id = c.source_claim_id
        AND c.load_batch_id = @load_batch_id
    WHERE im.load_batch_id = @load_batch_id
      AND c.source_claim_id IS NULL

    UNION ALL
    SELECT
        'DQ-CMP-007',
        'Incident workplace code must be populated',
        'raw.incident_extract',
        COUNT(*),
        'Medium',
        'Expected Review'
    FROM raw.incident_extract
    WHERE load_batch_id = @load_batch_id
      AND NULLIF(LTRIM(RTRIM(workplace_source_code)), '') IS NULL

    UNION ALL
    SELECT
        'DQ-MAP-002',
        'Incident workplace codes must exist in workplace reference',
        'raw.incident_extract',
        COUNT(*),
        'Medium',
        'Expected Review'
    FROM raw.incident_extract AS i
    LEFT JOIN raw.agencies_workplaces_reference AS w
        ON i.workplace_source_code = w.workplace_source_code
        AND w.load_batch_id = @load_batch_id
    WHERE i.load_batch_id = @load_batch_id
      AND w.workplace_source_code IS NULL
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
    'Key and relationship',
    PARSENAME(source_table, 2),
    PARSENAME(source_table, 1),
    severity,
    failed_record_count,
    CASE
        WHEN failed_record_count = 0 THEN 'Pass'
        ELSE 'Review'
    END AS check_status,
    expected_result,
    'Broken keys, duplicate identifiers, or missing reference mappings can affect joins, reconciliation, and reporting accuracy.',
    CASE
        WHEN failed_record_count = 0 THEN 'No action required.'
        WHEN expected_result = 'Expected Review' THEN 'Controlled synthetic issue. Document treatment before curated reporting.'
        ELSE 'Investigate and correct source, mapping, or load process before reporting.'
    END
FROM check_results;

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
ORDER BY check_id;
GO


SELECT
    source_payment_id,
    COUNT(*) AS duplicate_row_count
FROM raw.claim_payments
WHERE load_batch_id = (
    SELECT MAX(load_batch_id)
    FROM dq.load_batch
    WHERE batch_name = '2025-06 raw extract load'
)
GROUP BY source_payment_id
HAVING COUNT(*) > 1
ORDER BY source_payment_id;
GO


SELECT
    check_status,
    COUNT(*) AS result_count
FROM dq.data_quality_check_result
WHERE check_run_id = (
    SELECT MAX(check_run_id)
    FROM dq.data_quality_check_run
    WHERE check_run_name = '2025-06 key and relationship checks'
)
GROUP BY check_status;
