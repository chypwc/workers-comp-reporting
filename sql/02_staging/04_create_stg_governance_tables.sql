USE WorkersCompReporting;
GO

/*
    Staging governance and reporting obligation tables.

    Purpose:
    - convert raw conformance, reporting request, and reporting obligation extracts
      into typed SQL fields;
    - attach SQL-created entity keys from map.*_key_map tables;
    - preserve source references for audit and request tracking;
    - prepare governance data for FOI-style reporting, obligation tracking,
      conformance monitoring, and Power BI reporting.
*/

IF OBJECT_ID('stg.conformance_assessments', 'U') IS NOT NULL
    DROP TABLE stg.conformance_assessments;
GO

CREATE TABLE stg.conformance_assessments (
    conformance_assessment_key INT NULL,
    agency_key INT NULL,

    raw_record_id BIGINT NOT NULL,
    load_batch_id INT NULL,

    source_assessment_id NVARCHAR(50) NULL,
    financial_year NVARCHAR(20) NULL,
    assessment_period NVARCHAR(50) NULL,

    agency_source_code NVARCHAR(50) NULL,
    agency_reporting_name NVARCHAR(250) NULL,

    assessment_type NVARCHAR(150) NULL,
    assessment_date DATE NULL,

    conformance_score DECIMAL(9, 2) NULL,
    target_score DECIMAL(9, 2) NULL,
    conformance_rating_raw NVARCHAR(100) NULL,

    assessor_team NVARCHAR(150) NULL,

    source_system NVARCHAR(200) NULL,
    extract_date DATE NULL,
    reporting_period NVARCHAR(20) NULL,
    source_file_name NVARCHAR(260) NULL,
    loaded_at DATETIME2(0) NULL
);
GO

IF OBJECT_ID('stg.reporting_requests', 'U') IS NOT NULL
    DROP TABLE stg.reporting_requests;
GO

CREATE TABLE stg.reporting_requests (
    reporting_request_key INT NULL,

    raw_record_id BIGINT NOT NULL,
    load_batch_id INT NULL,

    source_request_id NVARCHAR(50) NULL,
    request_reference NVARCHAR(50) NULL,

    request_received_date DATE NULL,
    request_due_date DATE NULL,

    request_type_raw NVARCHAR(100) NULL,
    requester_type_raw NVARCHAR(100) NULL,
    business_area_raw NVARCHAR(150) NULL,
    request_status_raw NVARCHAR(100) NULL,
    priority_raw NVARCHAR(50) NULL,
    data_required_summary NVARCHAR(500) NULL,

    personal_information_requested_flag BIT NULL,
    disclosure_review_required_flag BIT NULL,
    approved_for_release_flag BIT NULL,
    completed_date DATE NULL,

    source_system NVARCHAR(200) NULL,
    extract_date DATE NULL,
    reporting_period NVARCHAR(20) NULL,
    source_file_name NVARCHAR(260) NULL,
    loaded_at DATETIME2(0) NULL
);
GO

IF OBJECT_ID('stg.reporting_obligations', 'U') IS NOT NULL
    DROP TABLE stg.reporting_obligations;
GO

CREATE TABLE stg.reporting_obligations (
    reporting_obligation_key INT NULL,

    raw_record_id BIGINT NOT NULL,
    load_batch_id INT NULL,

    source_obligation_id NVARCHAR(50) NULL,
    obligation_name NVARCHAR(250) NULL,
    obligation_type_raw NVARCHAR(150) NULL,
    recipient_raw NVARCHAR(150) NULL,
    frequency_raw NVARCHAR(50) NULL,

    reporting_period NVARCHAR(20) NULL,
    due_date DATE NULL,

    business_owner_raw NVARCHAR(150) NULL,
    data_owner_raw NVARCHAR(150) NULL,

    approval_required_flag BIT NULL,
    approval_status_raw NVARCHAR(100) NULL,
    approved_flag BIT NULL,

    submission_status_raw NVARCHAR(100) NULL,
    submitted_date DATE NULL,

    source_system NVARCHAR(200) NULL,
    extract_date DATE NULL,
    source_file_name NVARCHAR(260) NULL,
    loaded_at DATETIME2(0) NULL
);
GO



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


INSERT INTO stg.conformance_assessments (
    conformance_assessment_key,
    agency_key,

    raw_record_id,
    load_batch_id,

    source_assessment_id,
    financial_year,
    assessment_period,

    agency_source_code,
    agency_reporting_name,

    assessment_type,
    assessment_date,

    conformance_score,
    target_score,
    conformance_rating_raw,

    assessor_team,

    source_system,
    extract_date,
    reporting_period,
    source_file_name,
    loaded_at
)
SELECT
    cakm.conformance_assessment_key,
    ak.agency_key,

    r.raw_record_id,
    r.load_batch_id,

    r.source_assessment_id,
    r.financial_year,
    r.assessment_period,

    r.agency_source_code,
    r.agency_reporting_name,

    r.assessment_type,
    TRY_CONVERT(DATE, r.assessment_date) AS assessment_date,

    TRY_CONVERT(DECIMAL(9, 2), r.conformance_score) AS conformance_score,
    TRY_CONVERT(DECIMAL(9, 2), r.target_score) AS target_score,
    r.conformance_rating_raw,

    r.assessor_team,

    r.source_system,
    TRY_CONVERT(DATE, r.extract_date) AS extract_date,
    r.reporting_period,
    r.source_file_name,
    r.loaded_at
FROM raw.conformance_assessments AS r
LEFT JOIN map.conformance_assessment_key_map AS cakm
    ON r.source_assessment_id = cakm.source_assessment_id
LEFT JOIN map.agency_key_map AS ak
    ON r.agency_source_code = ak.agency_source_code
WHERE r.load_batch_id = @load_batch_id;



INSERT INTO stg.reporting_requests (
    reporting_request_key,

    raw_record_id,
    load_batch_id,

    source_request_id,
    request_reference,

    request_received_date,
    request_due_date,

    request_type_raw,
    requester_type_raw,
    business_area_raw,
    request_status_raw,
    priority_raw,
    data_required_summary,

    personal_information_requested_flag,
    disclosure_review_required_flag,
    approved_for_release_flag,
    completed_date,

    source_system,
    extract_date,
    reporting_period,
    source_file_name,
    loaded_at
)
SELECT
    rkm.reporting_request_key,

    r.raw_record_id,
    r.load_batch_id,

    r.source_request_id,
    r.request_reference,

    TRY_CONVERT(DATE, r.request_received_date) AS request_received_date,
    TRY_CONVERT(DATE, r.request_due_date) AS request_due_date,

    r.request_type_raw,
    r.requester_type_raw,
    r.business_area_raw,
    r.request_status_raw,
    r.priority_raw,
    r.data_required_summary,

    TRY_CONVERT(BIT, r.personal_information_requested_flag) AS personal_information_requested_flag,
    TRY_CONVERT(BIT, r.disclosure_review_required_flag) AS disclosure_review_required_flag,
    TRY_CONVERT(BIT, r.approved_for_release_flag) AS approved_for_release_flag,
    TRY_CONVERT(DATE, r.completed_date) AS completed_date,

    r.source_system,
    TRY_CONVERT(DATE, r.extract_date) AS extract_date,
    r.reporting_period,
    r.source_file_name,
    r.loaded_at
FROM raw.reporting_requests AS r
LEFT JOIN map.reporting_request_key_map AS rkm
    ON r.source_request_id = rkm.source_request_id
WHERE r.load_batch_id = @load_batch_id;


INSERT INTO stg.reporting_obligations (
    reporting_obligation_key,

    raw_record_id,
    load_batch_id,

    source_obligation_id,
    obligation_name,
    obligation_type_raw,
    recipient_raw,
    frequency_raw,

    reporting_period,
    due_date,

    business_owner_raw,
    data_owner_raw,

    approval_required_flag,
    approval_status_raw,
    approved_flag,

    submission_status_raw,
    submitted_date,

    source_system,
    extract_date,
    source_file_name,
    loaded_at
)
SELECT
    okm.reporting_obligation_key,

    r.raw_record_id,
    r.load_batch_id,

    r.source_obligation_id,
    r.obligation_name,
    r.obligation_type_raw,
    r.recipient_raw,
    r.frequency_raw,

    r.reporting_period,
    TRY_CONVERT(DATE, r.due_date) AS due_date,

    r.business_owner_raw,
    r.data_owner_raw,

    TRY_CONVERT(BIT, r.approval_required_flag) AS approval_required_flag,
    r.approval_status_raw,
    CASE
        WHEN r.approval_status_raw = 'Approved' THEN 1
        ELSE 0
    END AS approved_flag,

    r.submission_status_raw,
    TRY_CONVERT(DATE, r.submitted_date) AS submitted_date,

    r.source_system,
    TRY_CONVERT(DATE, r.extract_date) AS extract_date,
    r.source_file_name,
    r.loaded_at
FROM raw.reporting_obligations AS r
LEFT JOIN map.reporting_obligation_key_map AS okm
    ON r.source_obligation_id = okm.source_obligation_id
WHERE r.load_batch_id = @load_batch_id;
GO


SELECT 'stg.conformance_assessments' AS table_name, COUNT(*) AS row_count
FROM stg.conformance_assessments
UNION ALL
SELECT 'stg.reporting_requests', COUNT(*)
FROM stg.reporting_requests
UNION ALL
SELECT 'stg.reporting_obligations', COUNT(*)
FROM stg.reporting_obligations;
GO

SELECT
    'stg.conformance_assessments missing conformance_assessment_key' AS check_name,
    COUNT(*) AS issue_count
FROM stg.conformance_assessments
WHERE conformance_assessment_key IS NULL
UNION ALL
SELECT
    'stg.conformance_assessments missing agency_key',
    COUNT(*)
FROM stg.conformance_assessments
WHERE agency_key IS NULL
UNION ALL
SELECT
    'stg.reporting_requests missing reporting_request_key',
    COUNT(*)
FROM stg.reporting_requests
WHERE reporting_request_key IS NULL
UNION ALL
SELECT
    'stg.reporting_obligations missing reporting_obligation_key',
    COUNT(*)
FROM stg.reporting_obligations
WHERE reporting_obligation_key IS NULL;
GO

SELECT
    request_type_raw,
    request_status_raw,
    COUNT(*) AS request_count,
    SUM(CASE WHEN personal_information_requested_flag = 1 THEN 1 ELSE 0 END) AS personal_information_request_count,
    SUM(CASE WHEN disclosure_review_required_flag = 1 THEN 1 ELSE 0 END) AS disclosure_review_required_count,
    SUM(CASE WHEN approved_for_release_flag = 1 THEN 1 ELSE 0 END) AS approved_for_release_count
FROM stg.reporting_requests
GROUP BY
    request_type_raw,
    request_status_raw
ORDER BY
    request_type_raw,
    request_status_raw;
GO

SELECT
    obligation_type_raw,
    submission_status_raw,
    COUNT(*) AS obligation_count,
    SUM(CASE WHEN approval_required_flag = 1 THEN 1 ELSE 0 END) AS approval_required_count,
    SUM(CASE WHEN approved_flag = 1 THEN 1 ELSE 0 END) AS approved_count
FROM stg.reporting_obligations
GROUP BY
    obligation_type_raw,
    submission_status_raw
ORDER BY
    obligation_type_raw,
    submission_status_raw;
GO

SELECT
    conformance_rating_raw,
    COUNT(*) AS assessment_count,
    AVG(conformance_score) AS average_conformance_score,
    AVG(target_score) AS average_target_score
FROM stg.conformance_assessments
GROUP BY
    conformance_rating_raw
ORDER BY
    conformance_rating_raw;
GO
