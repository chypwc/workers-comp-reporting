USE WorkersCompReporting;
GO

/*
    Raw governance and reporting register tables.

    These tables preserve conformance, request, and obligation source extracts.
    They support reporting obligation monitoring, FOI-style controls, privacy
    review checks, and performance reporting.
*/

IF OBJECT_ID('raw.conformance_assessments', 'U') IS NULL
BEGIN
    CREATE TABLE raw.conformance_assessments (
        raw_record_id BIGINT IDENTITY(1,1) NOT NULL PRIMARY KEY,

        source_assessment_id NVARCHAR(50) NULL,
        financial_year NVARCHAR(20) NULL,
        assessment_period NVARCHAR(50) NULL,
        agency_source_code NVARCHAR(50) NULL,
        agency_reporting_name NVARCHAR(250) NULL,
        assessment_type NVARCHAR(150) NULL,
        assessment_date NVARCHAR(50) NULL,
        conformance_score NVARCHAR(50) NULL,
        conformance_rating_raw NVARCHAR(100) NULL,
        target_score NVARCHAR(50) NULL,
        assessor_team NVARCHAR(150) NULL,
        source_system NVARCHAR(200) NULL,
        extract_date NVARCHAR(50) NULL,
        reporting_period NVARCHAR(20) NULL,
        source_file_name NVARCHAR(260) NULL,

        load_batch_id INT NULL,
        loaded_at DATETIME2(0) NOT NULL DEFAULT SYSUTCDATETIME(),
        source_sheet_name NVARCHAR(128) NULL,
        source_row_number INT NULL,
        source_file_hash NVARCHAR(128) NULL,
        load_status NVARCHAR(50) NOT NULL DEFAULT 'Loaded'
    );
END;
GO

IF OBJECT_ID('raw.reporting_requests', 'U') IS NULL
BEGIN
    CREATE TABLE raw.reporting_requests (
        raw_record_id BIGINT IDENTITY(1,1) NOT NULL PRIMARY KEY,

        source_request_id NVARCHAR(50) NULL,
        request_reference NVARCHAR(50) NULL,
        request_received_date NVARCHAR(50) NULL,
        request_due_date NVARCHAR(50) NULL,
        request_type_raw NVARCHAR(100) NULL,
        requester_type_raw NVARCHAR(100) NULL,
        business_area_raw NVARCHAR(150) NULL,
        request_status_raw NVARCHAR(100) NULL,
        priority_raw NVARCHAR(50) NULL,
        data_required_summary NVARCHAR(500) NULL,
        personal_information_requested_flag NVARCHAR(50) NULL,
        disclosure_review_required_flag NVARCHAR(50) NULL,
        approved_for_release_flag NVARCHAR(50) NULL,
        completed_date NVARCHAR(50) NULL,
        source_system NVARCHAR(200) NULL,
        extract_date NVARCHAR(50) NULL,
        reporting_period NVARCHAR(20) NULL,
        source_file_name NVARCHAR(260) NULL,

        load_batch_id INT NULL,
        loaded_at DATETIME2(0) NOT NULL DEFAULT SYSUTCDATETIME(),
        source_sheet_name NVARCHAR(128) NULL,
        source_row_number INT NULL,
        source_file_hash NVARCHAR(128) NULL,
        load_status NVARCHAR(50) NOT NULL DEFAULT 'Loaded'
    );
END;
GO

IF OBJECT_ID('raw.reporting_obligations', 'U') IS NULL
BEGIN
    CREATE TABLE raw.reporting_obligations (
        raw_record_id BIGINT IDENTITY(1,1) NOT NULL PRIMARY KEY,

        source_obligation_id NVARCHAR(50) NULL,
        obligation_name NVARCHAR(250) NULL,
        obligation_type_raw NVARCHAR(150) NULL,
        recipient_raw NVARCHAR(150) NULL,
        frequency_raw NVARCHAR(50) NULL,
        reporting_period NVARCHAR(20) NULL,
        due_date NVARCHAR(50) NULL,
        business_owner_raw NVARCHAR(150) NULL,
        data_owner_raw NVARCHAR(150) NULL,
        approval_required_flag NVARCHAR(50) NULL,
        approval_status_raw NVARCHAR(100) NULL,
        submission_status_raw NVARCHAR(100) NULL,
        submitted_date NVARCHAR(50) NULL,
        source_system NVARCHAR(200) NULL,
        extract_date NVARCHAR(50) NULL,
        source_file_name NVARCHAR(260) NULL,

        load_batch_id INT NULL,
        loaded_at DATETIME2(0) NOT NULL DEFAULT SYSUTCDATETIME(),
        source_sheet_name NVARCHAR(128) NULL,
        source_row_number INT NULL,
        source_file_hash NVARCHAR(128) NULL,
        load_status NVARCHAR(50) NOT NULL DEFAULT 'Loaded'
    );
END;
GO

SELECT
    s.name AS schema_name,
    t.name AS table_name
FROM sys.tables AS t
INNER JOIN sys.schemas AS s
    ON t.schema_id = s.schema_id
WHERE s.name = 'raw'
  AND t.name IN (
      'conformance_assessments',
      'reporting_requests',
      'reporting_obligations'
)
ORDER BY t.name;
GO

DECLARE @reporting_period NVARCHAR(20) = '2025-06';
DECLARE @extract_date DATE = '2025-07-03';
DECLARE @reporting_period_token NVARCHAR(10) = REPLACE(@reporting_period, '-', '');
DECLARE @extract_date_token NVARCHAR(10) = FORMAT(@extract_date, 'yyyyMMdd');
DECLARE @sql NVARCHAR(MAX);

IF OBJECT_ID('raw.src_conformance_assessments', 'SN') IS NOT NULL
    DROP SYNONYM raw.src_conformance_assessments;

SET @sql = N'CREATE SYNONYM raw.src_conformance_assessments FOR raw.'
    + QUOTENAME(N'conformance_assessments_' + @reporting_period_token + N'_' + @extract_date_token);
EXEC sys.sp_executesql @sql;

IF OBJECT_ID('raw.src_reporting_requests', 'SN') IS NOT NULL
    DROP SYNONYM raw.src_reporting_requests;

SET @sql = N'CREATE SYNONYM raw.src_reporting_requests FOR raw.'
    + QUOTENAME(N'reporting_requests_' + @reporting_period_token + N'_' + @extract_date_token);
EXEC sys.sp_executesql @sql;

IF OBJECT_ID('raw.src_reporting_obligations', 'SN') IS NOT NULL
    DROP SYNONYM raw.src_reporting_obligations;

SET @sql = N'CREATE SYNONYM raw.src_reporting_obligations FOR raw.'
    + QUOTENAME(N'reporting_obligations_' + @reporting_period_token + N'_' + @extract_date_token);
EXEC sys.sp_executesql @sql;
GO

INSERT INTO raw.conformance_assessments (
    source_assessment_id,
    financial_year,
    assessment_period,
    agency_source_code,
    agency_reporting_name,
    assessment_type,
    assessment_date,
    conformance_score,
    conformance_rating_raw,
    target_score,
    assessor_team,
    source_system,
    extract_date,
    reporting_period,
    source_file_name,
    source_sheet_name,
    source_row_number,
    load_status
)
SELECT
    source_assessment_id,
    financial_year,
    assessment_period,
    agency_source_code,
    agency_reporting_name,
    assessment_type,
    CONVERT(NVARCHAR(50), assessment_date, 23),
    CAST(conformance_score AS NVARCHAR(50)),
    conformance_rating_raw,
    CAST(target_score AS NVARCHAR(50)),
    assessor_team,
    source_system,
    CONVERT(NVARCHAR(50), extract_date, 23),
    reporting_period,
    source_file_name,
    'Data',
    generated_source_row_number,
    'Loaded'
FROM (
    SELECT
        *,
        ROW_NUMBER() OVER (ORDER BY source_assessment_id) AS generated_source_row_number
    FROM raw.src_conformance_assessments
) AS source_rows
WHERE NOT EXISTS (
    SELECT 1
    FROM raw.conformance_assessments AS existing
    WHERE existing.source_file_name = source_rows.source_file_name
      AND existing.source_row_number = source_rows.generated_source_row_number
);
GO

INSERT INTO raw.reporting_requests (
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
    source_sheet_name,
    source_row_number,
    load_status
)
SELECT
    source_request_id,
    request_reference,
    CONVERT(NVARCHAR(50), request_received_date, 23),
    CONVERT(NVARCHAR(50), request_due_date, 23),
    request_type_raw,
    requester_type_raw,
    business_area_raw,
    request_status_raw,
    priority_raw,
    data_required_summary,
    CAST(personal_information_requested_flag AS NVARCHAR(50)),
    CAST(disclosure_review_required_flag AS NVARCHAR(50)),
    CAST(approved_for_release_flag AS NVARCHAR(50)),
    CONVERT(NVARCHAR(50), completed_date, 23),
    source_system,
    CONVERT(NVARCHAR(50), extract_date, 23),
    reporting_period,
    source_file_name,
    'Data',
    generated_source_row_number,
    'Loaded'
FROM (
    SELECT
        *,
        ROW_NUMBER() OVER (ORDER BY source_request_id) AS generated_source_row_number
    FROM raw.src_reporting_requests
) AS source_rows
WHERE NOT EXISTS (
    SELECT 1
    FROM raw.reporting_requests AS existing
    WHERE existing.source_file_name = source_rows.source_file_name
      AND existing.source_row_number = source_rows.generated_source_row_number
);
GO

INSERT INTO raw.reporting_obligations (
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
    submission_status_raw,
    submitted_date,
    source_system,
    extract_date,
    source_file_name,
    source_sheet_name,
    source_row_number,
    load_status
)
SELECT
    source_obligation_id,
    obligation_name,
    obligation_type_raw,
    recipient_raw,
    frequency_raw,
    reporting_period,
    CONVERT(NVARCHAR(50), due_date, 23),
    business_owner_raw,
    data_owner_raw,
    CAST(approval_required_flag AS NVARCHAR(50)),
    approval_status_raw,
    submission_status_raw,
    CONVERT(NVARCHAR(50), submitted_date, 23),
    source_system,
    CONVERT(NVARCHAR(50), extract_date, 23),
    source_file_name,
    'Data',
    generated_source_row_number,
    'Loaded'
FROM (
    SELECT
        *,
        ROW_NUMBER() OVER (ORDER BY source_obligation_id) AS generated_source_row_number
    FROM raw.src_reporting_obligations
) AS source_rows
WHERE NOT EXISTS (
    SELECT 1
    FROM raw.reporting_obligations AS existing
    WHERE existing.source_file_name = source_rows.source_file_name
      AND existing.source_row_number = source_rows.generated_source_row_number
);
GO

SELECT 'raw.conformance_assessments' AS table_name, COUNT(*) AS row_count
FROM raw.conformance_assessments
UNION ALL
SELECT 'raw.reporting_requests', COUNT(*)
FROM raw.reporting_requests
UNION ALL
SELECT 'raw.reporting_obligations', COUNT(*)
FROM raw.reporting_obligations;
GO

IF OBJECT_ID('raw.src_conformance_assessments', 'SN') IS NOT NULL
    DROP SYNONYM raw.src_conformance_assessments;

IF OBJECT_ID('raw.src_reporting_requests', 'SN') IS NOT NULL
    DROP SYNONYM raw.src_reporting_requests;

IF OBJECT_ID('raw.src_reporting_obligations', 'SN') IS NOT NULL
    DROP SYNONYM raw.src_reporting_obligations;
GO
