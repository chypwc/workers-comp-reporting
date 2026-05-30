USE WorkersCompReporting;
GO

/*
    Privacy and sensitive data classification checks.

    Purpose:
    - identify sensitive fields held in the raw custody layer;
    - confirm disclosure-related requests have a disclosure review;
    - identify small-count groups that would need suppression in an FOI-style output.

    These checks do not mean the raw data is wrong. In a production-style workflow,
    raw tables may contain sensitive source identifiers for lineage and audit.
    The important control is that curated reporting outputs remove or aggregate them.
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
    THROW 50001, 'No load batch found for the selected reporting period. Run sql/00_admin/02_assign_raw_load_batch.sql first.', 1;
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
    CONCAT(@reporting_period, ' privacy and sensitivity classification checks'),
    'Started',
    'Stores privacy, sensitivity, source identifier, FOI, and small-count suppression check results.'
);

SET @check_run_id = SCOPE_IDENTITY();


DECLARE @privacy_results TABLE (
    check_id NVARCHAR(50),
    check_name NVARCHAR(250),
    source_table NVARCHAR(150),
    sensitivity_level NVARCHAR(50),
    record_count INT,
    check_status NVARCHAR(50),
    expected_result NVARCHAR(50),
    required_control NVARCHAR(500)
);

INSERT INTO @privacy_results (
    check_id,
    check_name,
    source_table,
    sensitivity_level,
    record_count,
    check_status,
    expected_result,
    required_control
)
SELECT
    'PRV-ID-001',
    'Employee numbers are present only in raw worker reference',
    'raw.worker_reference',
    'High',
    COUNT(*),
    CASE WHEN COUNT(*) > 0 THEN 'Review' ELSE 'Pass' END,
    'Expected Review',
    'Restrict raw access. Exclude employee_number from staging outputs, marts, Power BI, Excel packs, and FOI-style extracts.'
FROM raw.worker_reference
WHERE load_batch_id = @load_batch_id
  AND NULLIF(LTRIM(RTRIM(employee_number)), '') IS NOT NULL;

INSERT INTO @privacy_results
SELECT
    'PRV-ID-002',
    'Source worker IDs are present in operational raw extracts',
    'raw.incident_extract / raw.claims_extract / raw.injury_management_cases / raw.claim_payments',
    'High',
    (
        SELECT COUNT(*) FROM raw.incident_extract WHERE load_batch_id = @load_batch_id AND NULLIF(LTRIM(RTRIM(source_worker_id)), '') IS NOT NULL
    )
    + (
        SELECT COUNT(*) FROM raw.claims_extract WHERE load_batch_id = @load_batch_id AND NULLIF(LTRIM(RTRIM(source_worker_id)), '') IS NOT NULL
    )
    + (
        SELECT COUNT(*) FROM raw.injury_management_cases WHERE load_batch_id = @load_batch_id AND NULLIF(LTRIM(RTRIM(source_worker_id)), '') IS NOT NULL
    )
    + (
        SELECT COUNT(*) FROM raw.claim_payments WHERE load_batch_id = @load_batch_id AND NULLIF(LTRIM(RTRIM(source_worker_id)), '') IS NOT NULL
    ),
    'Review',
    'Expected Review',
    'Use source_worker_id for raw lineage only. Replace with reporting-safe surrogate keys in conformed and mart layers.';

INSERT INTO @privacy_results
SELECT
    'PRV-CLM-001',
    'Claim numbers are present in claim/payment/status raw extracts',
    'raw.claims_extract / raw.claim_status_history / raw.claim_payments',
    'Medium to High',
    (
        SELECT COUNT(*) FROM raw.claims_extract WHERE load_batch_id = @load_batch_id AND NULLIF(LTRIM(RTRIM(claim_number)), '') IS NOT NULL
    )
    + (
        SELECT COUNT(*) FROM raw.claim_status_history WHERE load_batch_id = @load_batch_id AND NULLIF(LTRIM(RTRIM(claim_number)), '') IS NOT NULL
    )
    + (
        SELECT COUNT(*) FROM raw.claim_payments WHERE load_batch_id = @load_batch_id AND NULLIF(LTRIM(RTRIM(claim_number)), '') IS NOT NULL
    ),
    'Review',
    'Expected Review',
    'Treat claim_number as source-system traceability data. Exclude from external outputs unless specifically approved.';

INSERT INTO @privacy_results
SELECT
    'PRV-HLT-001',
    'Psychological injury records are present in raw claims/incidents',
    'raw.incident_extract / raw.claims_extract',
    'High',
    (
        SELECT COUNT(*)
        FROM raw.incident_extract
        WHERE load_batch_id = @load_batch_id
          AND psychological_physical_flag = 'Psychological'
    )
    + (
        SELECT COUNT(*)
        FROM raw.claims_extract
        WHERE load_batch_id = @load_batch_id
          AND psychological_physical_flag = 'Psychological'
    ),
    'Review',
    'Expected Review',
    'Report psychological injury only in aggregate. Apply small-count suppression for external or FOI-style outputs.';

INSERT INTO @privacy_results
SELECT
    'PRV-FIN-001',
    'Payment-level claim financial rows are present in raw payments',
    'raw.claim_payments',
    'Medium to High',
    COUNT(*),
    CASE WHEN COUNT(*) > 0 THEN 'Review' ELSE 'Pass' END,
    'Expected Review',
    'Use payment-level data for reconciliation and analysis. Report externally at aggregated claim, agency, period, or category level.'
FROM raw.claim_payments
WHERE load_batch_id = @load_batch_id
  AND TRY_CONVERT(DECIMAL(18, 2), payment_amount) IS NOT NULL;

INSERT INTO @privacy_results
SELECT
    'PRV-FOI-001',
    'FOI-style requests requesting personal information must have disclosure review',
    'raw.reporting_requests',
    'High',
    COUNT(*),
    CASE WHEN COUNT(*) = 0 THEN 'Pass' ELSE 'Review' END,
    'Expected Review',
    'Before release, complete disclosure review and record approval status.'
FROM raw.reporting_requests
WHERE load_batch_id = @load_batch_id
  AND (
      request_type_raw = 'FOI-style'
      OR personal_information_requested_flag = '1'
  )
  AND ISNULL(disclosure_review_required_flag, '0') <> '1';

WITH foi_claim_groups AS (
    SELECT
        agency_source_code,
        injury_type_raw,
        COUNT(*) AS claim_count
    FROM raw.claims_extract
    WHERE load_batch_id = @load_batch_id
    GROUP BY
        agency_source_code,
        injury_type_raw
)
INSERT INTO @privacy_results
SELECT
    'PRV-FOI-002',
    'FOI-style claim groups below small-count suppression threshold',
    'raw.claims_extract',
    'Medium to High',
    COUNT(*),
    CASE WHEN COUNT(*) = 0 THEN 'Pass' ELSE 'Review' END,
    'Expected Review',
    'For external extracts, suppress grouped claim counts from 1 to 4 and suppress related measures.'
FROM foi_claim_groups
WHERE claim_count BETWEEN 1 AND 4;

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
    'Privacy and sensitivity controls',
    CASE
        WHEN CHARINDEX(' / ', source_table) = 0 THEN PARSENAME(source_table, 2)
        ELSE 'raw'
    END AS source_schema_name,
    CASE
        WHEN CHARINDEX(' / ', source_table) = 0 THEN PARSENAME(source_table, 1)
        ELSE REPLACE(source_table, 'raw.', '')
    END AS source_table_name,
    sensitivity_level,
    record_count,
    check_status,
    expected_result,
    'Sensitive, identifying, financial, health, or FOI-related data must be controlled before broad stakeholder reporting or external release.',
    required_control
FROM @privacy_results;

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
    expected_result,
    recommended_action
FROM dq.data_quality_check_result
WHERE check_run_id = @check_run_id
ORDER BY check_id;


SELECT
    agency_source_code,
    injury_type_raw,
    COUNT(*) AS claim_count,
    'Suppress for FOI-style output because count is between 1 and 4' AS suppression_action
FROM raw.claims_extract
WHERE load_batch_id = @load_batch_id
GROUP BY
    agency_source_code,
    injury_type_raw
HAVING COUNT(*) BETWEEN 1 AND 4
ORDER BY
    agency_source_code,
    injury_type_raw;
GO
