USE WorkersCompReporting;
GO

/*
    Claim lifecycle and operational validity checks.

    These checks validate date sequences, claim closure completeness, payment
    timing, lost-time consistency, return-to-work timing, and reporting register
    workflow logic. Review results are expected where controlled hard defects
    were deliberately seeded into the raw extracts.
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
    CONCAT(@reporting_period, ' claim lifecycle and operational validity checks'),
    'Started',
    'Stores claim lifecycle, payment timing, return-to-work, and reporting workflow check results.'
);

SET @check_run_id = SCOPE_IDENTITY();



WITH check_results AS (
    SELECT
        'DQ-DAT-INC-001' AS check_id,
        'Incident reported date cannot be before incident date' AS check_name,
        'raw.incident_extract' AS source_table,
        'High' AS severity,
        COUNT(*) AS failed_record_count,
        'Expected Review' AS expected_result
    FROM raw.incident_extract
    WHERE load_batch_id = @load_batch_id
      AND TRY_CONVERT(date, incident_reported_date) < TRY_CONVERT(date, incident_date)

    UNION ALL
    SELECT
        'DQ-DAT-CLM-001',
        'Claim accepted date cannot be before claim lodgement date',
        'raw.claims_extract',
        'High',
        COUNT(*),
        'Expected Review'
    FROM raw.claims_extract
    WHERE load_batch_id = @load_batch_id
      AND TRY_CONVERT(date, claim_accepted_date) < TRY_CONVERT(date, claim_lodgement_date)

    UNION ALL
    SELECT
        'DQ-DAT-CLM-002',
        'Claim closed date cannot be before claim lodgement date',
        'raw.claims_extract',
        'High',
        COUNT(*),
        'Expected Pass'
    FROM raw.claims_extract
    WHERE load_batch_id = @load_batch_id
      AND TRY_CONVERT(date, claim_closed_date) < TRY_CONVERT(date, claim_lodgement_date)

    UNION ALL
    SELECT
        'DQ-CMP-CLM-001',
        'Closed claims must have a close date',
        'raw.claims_extract',
        'High',
        COUNT(*),
        'Expected Review'
    FROM raw.claims_extract
    WHERE load_batch_id = @load_batch_id
      AND claim_status_raw = 'Closed'
      AND NULLIF(LTRIM(RTRIM(claim_closed_date)), '') IS NULL

    UNION ALL
    SELECT
        'DQ-DAT-PAY-001',
        'Payment date cannot be before claim lodgement date',
        'raw.claim_payments',
        'High',
        COUNT(*),
        'Expected Review'
    FROM raw.claim_payments AS p
    INNER JOIN raw.claims_extract AS c
        ON p.source_claim_id = c.source_claim_id
        AND c.load_batch_id = @load_batch_id
    WHERE p.load_batch_id = @load_batch_id
      AND TRY_CONVERT(date, p.payment_date) < TRY_CONVERT(date, c.claim_lodgement_date)

    UNION ALL
    SELECT
        'DQ-DAT-PAY-002',
        'Payment posting date cannot be before payment date',
        'raw.claim_payments',
        'Medium',
        COUNT(*),
        'Expected Pass'
    FROM raw.claim_payments
    WHERE load_batch_id = @load_batch_id
      AND TRY_CONVERT(date, posting_date) < TRY_CONVERT(date, payment_date)

    UNION ALL
    SELECT
        'DQ-CON-PAY-001',
        'Weekly compensation payments should link to lost-time claims',
        'raw.claim_payments',
        'Medium',
        COUNT(*),
        'Expected Pass'
    FROM raw.claim_payments AS p
    INNER JOIN raw.claims_extract AS c
        ON p.source_claim_id = c.source_claim_id
        AND c.load_batch_id = @load_batch_id
    WHERE p.load_batch_id = @load_batch_id
      AND p.payment_category_raw = 'Weekly Compensation'
      AND c.lost_time_flag NOT IN ('True', '1')

    UNION ALL
    SELECT
        'DQ-CON-CLM-001',
        'Lost-time claims should have days lost greater than zero',
        'raw.claims_extract',
        'Medium',
        COUNT(*),
        'Expected Pass'
    FROM raw.claims_extract
    WHERE load_batch_id = @load_batch_id
      AND lost_time_flag IN ('True', '1')
      AND TRY_CONVERT(int, days_lost_to_date) <= 0

    UNION ALL
    SELECT
        'DQ-CON-CLM-002',
        'Non-lost-time claims should not have days lost',
        'raw.claims_extract',
        'Medium',
        COUNT(*),
        'Expected Pass'
    FROM raw.claims_extract
    WHERE load_batch_id = @load_batch_id
      AND lost_time_flag NOT IN ('True', '1')
      AND TRY_CONVERT(int, days_lost_to_date) > 0

    UNION ALL
    SELECT
        'DQ-DAT-IM-001',
        'Initial contact date cannot be before case open date',
        'raw.injury_management_cases',
        'Medium',
        COUNT(*),
        'Expected Pass'
    FROM raw.injury_management_cases
    WHERE load_batch_id = @load_batch_id
      AND TRY_CONVERT(date, initial_contact_date) < TRY_CONVERT(date, case_open_date)

    UNION ALL
    SELECT
        'DQ-DAT-IM-002',
        'Actual return-to-work date cannot be before case open date',
        'raw.injury_management_cases',
        'Medium',
        COUNT(*),
        'Expected Pass'
    FROM raw.injury_management_cases
    WHERE load_batch_id = @load_batch_id
      AND TRY_CONVERT(date, actual_return_to_work_date) < TRY_CONVERT(date, case_open_date)

    UNION ALL
    SELECT
        'DQ-DAT-IM-003',
        'Case close date cannot be before case open date',
        'raw.injury_management_cases',
        'Medium',
        COUNT(*),
        'Expected Pass'
    FROM raw.injury_management_cases
    WHERE load_batch_id = @load_batch_id
      AND TRY_CONVERT(date, case_close_date) < TRY_CONVERT(date, case_open_date)

    UNION ALL
    SELECT
        'DQ-OBL-REQ-001',
        'Reporting request due date cannot be before received date',
        'raw.reporting_requests',
        'Medium',
        COUNT(*),
        'Expected Pass'
    FROM raw.reporting_requests
    WHERE load_batch_id = @load_batch_id
      AND TRY_CONVERT(date, request_due_date) < TRY_CONVERT(date, request_received_date)

    UNION ALL
    SELECT
        'DQ-OBL-REQ-002',
        'FOI-style requests must have disclosure review',
        'raw.reporting_requests',
        'High',
        COUNT(*),
        'Expected Review'
    FROM raw.reporting_requests
    WHERE load_batch_id = @load_batch_id
      AND request_type_raw = 'FOI-style'
      AND disclosure_review_required_flag NOT IN ('True', '1')

    UNION ALL
    SELECT
        'DQ-OBL-REQ-003',
        'Personal information requests must have disclosure review',
        'raw.reporting_requests',
        'High',
        COUNT(*),
        'Expected Review'
    FROM raw.reporting_requests
    WHERE load_batch_id = @load_batch_id
      AND personal_information_requested_flag IN ('True', '1')
      AND disclosure_review_required_flag NOT IN ('True', '1')

    UNION ALL
    SELECT
        'DQ-OBL-OBL-001',
        'Submitted obligations requiring approval should be approved',
        'raw.reporting_obligations',
        'High',
        COUNT(*),
        'Expected Review'
    FROM raw.reporting_obligations
    WHERE load_batch_id = @load_batch_id
      AND submission_status_raw = 'Submitted'
      AND approval_required_flag IN ('True', '1')
      AND approval_status_raw <> 'Approved'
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
    'Claim lifecycle and operational validity',
    PARSENAME(source_table, 2),
    PARSENAME(source_table, 1),
    severity,
    failed_record_count,
    CASE
        WHEN failed_record_count = 0 THEN 'Pass'
        ELSE 'Review'
    END AS check_status,
    expected_result,
    'Lifecycle, timing, or reporting workflow defects can affect operational reporting, financial interpretation, FOI readiness, and stakeholder confidence.',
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
