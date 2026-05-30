USE WorkersCompReporting;
GO

/*
    Raw operational tables.

    These tables preserve the source-shaped incident, claim, claim status,
    injury management, and payment extracts. Source values are kept as text in
    the raw layer. Type conversion and business validation happen later in stg,
    int, dq, and mart objects.
*/

IF OBJECT_ID('raw.incident_extract', 'U') IS NULL
BEGIN
    CREATE TABLE raw.incident_extract (
        raw_record_id BIGINT IDENTITY(1,1) NOT NULL PRIMARY KEY,

        source_incident_id NVARCHAR(50) NULL,
        incident_number NVARCHAR(50) NULL,
        source_worker_id NVARCHAR(50) NULL,
        agency_source_code NVARCHAR(50) NULL,
        business_unit_source_code NVARCHAR(50) NULL,
        workplace_source_code NVARCHAR(50) NULL,
        incident_date NVARCHAR(50) NULL,
        incident_reported_date NVARCHAR(50) NULL,
        injury_type_raw NVARCHAR(150) NULL,
        injury_mechanism_raw NVARCHAR(150) NULL,
        psychological_physical_flag NVARCHAR(50) NULL,
        serious_incident_flag NVARCHAR(50) NULL,
        lost_time_flag NVARCHAR(50) NULL,
        initial_days_lost NVARCHAR(50) NULL,
        incident_status_raw NVARCHAR(100) NULL,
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

IF OBJECT_ID('raw.claims_extract', 'U') IS NULL
BEGIN
    CREATE TABLE raw.claims_extract (
        raw_record_id BIGINT IDENTITY(1,1) NOT NULL PRIMARY KEY,

        source_claim_id NVARCHAR(50) NULL,
        claim_number NVARCHAR(50) NULL,
        source_incident_id NVARCHAR(50) NULL,
        source_worker_id NVARCHAR(50) NULL,
        agency_source_code NVARCHAR(50) NULL,
        business_unit_source_code NVARCHAR(50) NULL,
        workplace_source_code NVARCHAR(50) NULL,
        claim_lodgement_date NVARCHAR(50) NULL,
        claim_accepted_date NVARCHAR(50) NULL,
        claim_closed_date NVARCHAR(50) NULL,
        claim_status_raw NVARCHAR(100) NULL,
        claim_type_raw NVARCHAR(150) NULL,
        liability_status_raw NVARCHAR(100) NULL,
        injury_type_raw NVARCHAR(150) NULL,
        psychological_physical_flag NVARCHAR(50) NULL,
        lost_time_flag NVARCHAR(50) NULL,
        days_lost_to_date NVARCHAR(50) NULL,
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

IF OBJECT_ID('raw.claim_status_history', 'U') IS NULL
BEGIN
    CREATE TABLE raw.claim_status_history (
        raw_record_id BIGINT IDENTITY(1,1) NOT NULL PRIMARY KEY,

        source_claim_status_history_id NVARCHAR(50) NULL,
        source_claim_id NVARCHAR(50) NULL,
        claim_number NVARCHAR(50) NULL,
        status_effective_date NVARCHAR(50) NULL,
        claim_status_raw NVARCHAR(100) NULL,
        status_reason_raw NVARCHAR(250) NULL,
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

IF OBJECT_ID('raw.injury_management_cases', 'U') IS NULL
BEGIN
    CREATE TABLE raw.injury_management_cases (
        raw_record_id BIGINT IDENTITY(1,1) NOT NULL PRIMARY KEY,

        source_case_id NVARCHAR(50) NULL,
        case_number NVARCHAR(50) NULL,
        source_incident_id NVARCHAR(50) NULL,
        source_claim_id NVARCHAR(50) NULL,
        source_worker_id NVARCHAR(50) NULL,
        agency_source_code NVARCHAR(50) NULL,
        business_unit_source_code NVARCHAR(50) NULL,
        workplace_source_code NVARCHAR(50) NULL,
        case_open_date NVARCHAR(50) NULL,
        case_close_date NVARCHAR(50) NULL,
        case_status_raw NVARCHAR(100) NULL,
        case_type_raw NVARCHAR(100) NULL,
        initial_contact_date NVARCHAR(50) NULL,
        return_to_work_plan_required_flag NVARCHAR(50) NULL,
        return_to_work_plan_start_date NVARCHAR(50) NULL,
        return_to_work_goal_date NVARCHAR(50) NULL,
        actual_return_to_work_date NVARCHAR(50) NULL,
        capacity_status_raw NVARCHAR(100) NULL,
        suitable_duties_flag NVARCHAR(50) NULL,
        days_lost_to_date NVARCHAR(50) NULL,
        case_review_due_date NVARCHAR(50) NULL,
        case_review_completed_date NVARCHAR(50) NULL,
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

IF OBJECT_ID('raw.claim_payments', 'U') IS NULL
BEGIN
    CREATE TABLE raw.claim_payments (
        raw_record_id BIGINT IDENTITY(1,1) NOT NULL PRIMARY KEY,

        source_payment_id NVARCHAR(50) NULL,
        source_claim_id NVARCHAR(50) NULL,
        claim_number NVARCHAR(50) NULL,
        source_worker_id NVARCHAR(50) NULL,
        agency_source_code NVARCHAR(50) NULL,
        business_unit_source_code NVARCHAR(50) NULL,
        workplace_source_code NVARCHAR(50) NULL,
        payment_date NVARCHAR(50) NULL,
        posting_date NVARCHAR(50) NULL,
        payment_category_raw NVARCHAR(150) NULL,
        payment_status_raw NVARCHAR(100) NULL,
        payment_amount NVARCHAR(50) NULL,
        recovery_amount NVARCHAR(50) NULL,
        gst_amount NVARCHAR(50) NULL,
        financial_year NVARCHAR(20) NULL,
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

SELECT
    s.name AS schema_name,
    t.name AS table_name
FROM sys.tables AS t
INNER JOIN sys.schemas AS s
    ON t.schema_id = s.schema_id
WHERE s.name = 'raw'
  AND t.name IN (
      'incident_extract',
      'claims_extract',
      'claim_status_history',
      'injury_management_cases',
      'claim_payments'
)
ORDER BY t.name;
GO

DECLARE @reporting_period NVARCHAR(20) = '2025-06';
DECLARE @extract_date DATE = '2025-07-03';
DECLARE @reporting_period_token NVARCHAR(10) = REPLACE(@reporting_period, '-', '');
DECLARE @extract_date_token NVARCHAR(10) = FORMAT(@extract_date, 'yyyyMMdd');
DECLARE @sql NVARCHAR(MAX);

IF OBJECT_ID('raw.src_incident_extract', 'SN') IS NOT NULL
    DROP SYNONYM raw.src_incident_extract;

SET @sql = N'CREATE SYNONYM raw.src_incident_extract FOR raw.'
    + QUOTENAME(N'incident_extract_' + @reporting_period_token + N'_' + @extract_date_token);
EXEC sys.sp_executesql @sql;

IF OBJECT_ID('raw.src_claims_extract', 'SN') IS NOT NULL
    DROP SYNONYM raw.src_claims_extract;

SET @sql = N'CREATE SYNONYM raw.src_claims_extract FOR raw.'
    + QUOTENAME(N'claims_extract_' + @reporting_period_token + N'_' + @extract_date_token);
EXEC sys.sp_executesql @sql;

IF OBJECT_ID('raw.src_claim_status_history', 'SN') IS NOT NULL
    DROP SYNONYM raw.src_claim_status_history;

SET @sql = N'CREATE SYNONYM raw.src_claim_status_history FOR raw.'
    + QUOTENAME(N'claim_status_history_' + @reporting_period_token + N'_' + @extract_date_token);
EXEC sys.sp_executesql @sql;

IF OBJECT_ID('raw.src_injury_management_cases', 'SN') IS NOT NULL
    DROP SYNONYM raw.src_injury_management_cases;

SET @sql = N'CREATE SYNONYM raw.src_injury_management_cases FOR raw.'
    + QUOTENAME(N'injury_management_cases_' + @reporting_period_token + N'_' + @extract_date_token);
EXEC sys.sp_executesql @sql;

IF OBJECT_ID('raw.src_claim_payments', 'SN') IS NOT NULL
    DROP SYNONYM raw.src_claim_payments;

SET @sql = N'CREATE SYNONYM raw.src_claim_payments FOR raw.'
    + QUOTENAME(N'claim_payments_' + @reporting_period_token + N'_' + @extract_date_token);
EXEC sys.sp_executesql @sql;
GO

INSERT INTO raw.incident_extract (
    source_incident_id,
    incident_number,
    source_worker_id,
    agency_source_code,
    business_unit_source_code,
    workplace_source_code,
    incident_date,
    incident_reported_date,
    injury_type_raw,
    injury_mechanism_raw,
    psychological_physical_flag,
    serious_incident_flag,
    lost_time_flag,
    initial_days_lost,
    incident_status_raw,
    source_system,
    extract_date,
    reporting_period,
    source_file_name,
    source_sheet_name,
    source_row_number,
    load_status
)
SELECT
    source_incident_id,
    incident_number,
    source_worker_id,
    agency_source_code,
    business_unit_source_code,
    workplace_source_code,
    CONVERT(NVARCHAR(50), incident_date, 23),
    CONVERT(NVARCHAR(50), incident_reported_date, 23),
    injury_type_raw,
    injury_mechanism_raw,
    psychological_physical_flag,
    CAST(serious_incident_flag AS NVARCHAR(50)),
    CAST(lost_time_flag AS NVARCHAR(50)),
    CAST(initial_days_lost AS NVARCHAR(50)),
    incident_status_raw,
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
        ROW_NUMBER() OVER (ORDER BY source_incident_id) AS generated_source_row_number
    FROM raw.src_incident_extract
) AS source_rows
WHERE NOT EXISTS (
    SELECT 1
    FROM raw.incident_extract AS existing
    WHERE existing.source_file_name = source_rows.source_file_name
      AND existing.source_row_number = source_rows.generated_source_row_number
);
GO

INSERT INTO raw.claims_extract (
    source_claim_id,
    claim_number,
    source_incident_id,
    source_worker_id,
    agency_source_code,
    business_unit_source_code,
    workplace_source_code,
    claim_lodgement_date,
    claim_accepted_date,
    claim_closed_date,
    claim_status_raw,
    claim_type_raw,
    liability_status_raw,
    injury_type_raw,
    psychological_physical_flag,
    lost_time_flag,
    days_lost_to_date,
    source_system,
    extract_date,
    reporting_period,
    source_file_name,
    source_sheet_name,
    source_row_number,
    load_status
)
SELECT
    source_claim_id,
    claim_number,
    source_incident_id,
    source_worker_id,
    agency_source_code,
    business_unit_source_code,
    workplace_source_code,
    CONVERT(NVARCHAR(50), claim_lodgement_date, 23),
    CONVERT(NVARCHAR(50), claim_accepted_date, 23),
    CONVERT(NVARCHAR(50), claim_closed_date, 23),
    claim_status_raw,
    claim_type_raw,
    liability_status_raw,
    injury_type_raw,
    psychological_physical_flag,
    CAST(lost_time_flag AS NVARCHAR(50)),
    CAST(days_lost_to_date AS NVARCHAR(50)),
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
        ROW_NUMBER() OVER (ORDER BY source_claim_id) AS generated_source_row_number
    FROM raw.src_claims_extract
) AS source_rows
WHERE NOT EXISTS (
    SELECT 1
    FROM raw.claims_extract AS existing
    WHERE existing.source_file_name = source_rows.source_file_name
      AND existing.source_row_number = source_rows.generated_source_row_number
);
GO

INSERT INTO raw.claim_status_history (
    source_claim_status_history_id,
    source_claim_id,
    claim_number,
    status_effective_date,
    claim_status_raw,
    status_reason_raw,
    source_system,
    extract_date,
    reporting_period,
    source_file_name,
    source_sheet_name,
    source_row_number,
    load_status
)
SELECT
    source_claim_status_history_id,
    source_claim_id,
    claim_number,
    CONVERT(NVARCHAR(50), status_effective_date, 23),
    claim_status_raw,
    status_reason_raw,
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
        ROW_NUMBER() OVER (
            ORDER BY source_claim_id, status_effective_date, source_claim_status_history_id
        ) AS generated_source_row_number
    FROM raw.src_claim_status_history
) AS source_rows
WHERE NOT EXISTS (
    SELECT 1
    FROM raw.claim_status_history AS existing
    WHERE existing.source_file_name = source_rows.source_file_name
      AND existing.source_row_number = source_rows.generated_source_row_number
);
GO

INSERT INTO raw.injury_management_cases (
    source_case_id,
    case_number,
    source_incident_id,
    source_claim_id,
    source_worker_id,
    agency_source_code,
    business_unit_source_code,
    workplace_source_code,
    case_open_date,
    case_close_date,
    case_status_raw,
    case_type_raw,
    initial_contact_date,
    return_to_work_plan_required_flag,
    return_to_work_plan_start_date,
    return_to_work_goal_date,
    actual_return_to_work_date,
    capacity_status_raw,
    suitable_duties_flag,
    days_lost_to_date,
    case_review_due_date,
    case_review_completed_date,
    source_system,
    extract_date,
    reporting_period,
    source_file_name,
    source_sheet_name,
    source_row_number,
    load_status
)
SELECT
    source_case_id,
    case_number,
    source_incident_id,
    source_claim_id,
    source_worker_id,
    agency_source_code,
    business_unit_source_code,
    workplace_source_code,
    CONVERT(NVARCHAR(50), case_open_date, 23),
    CONVERT(NVARCHAR(50), case_close_date, 23),
    case_status_raw,
    case_type_raw,
    CONVERT(NVARCHAR(50), initial_contact_date, 23),
    CAST(return_to_work_plan_required_flag AS NVARCHAR(50)),
    CONVERT(NVARCHAR(50), return_to_work_plan_start_date, 23),
    CONVERT(NVARCHAR(50), return_to_work_goal_date, 23),
    CONVERT(NVARCHAR(50), actual_return_to_work_date, 23),
    capacity_status_raw,
    CAST(suitable_duties_flag AS NVARCHAR(50)),
    CAST(days_lost_to_date AS NVARCHAR(50)),
    CONVERT(NVARCHAR(50), case_review_due_date, 23),
    CONVERT(NVARCHAR(50), case_review_completed_date, 23),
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
        ROW_NUMBER() OVER (ORDER BY source_case_id) AS generated_source_row_number
    FROM raw.src_injury_management_cases
) AS source_rows
WHERE NOT EXISTS (
    SELECT 1
    FROM raw.injury_management_cases AS existing
    WHERE existing.source_file_name = source_rows.source_file_name
      AND existing.source_row_number = source_rows.generated_source_row_number
);
GO

INSERT INTO raw.claim_payments (
    source_payment_id,
    source_claim_id,
    claim_number,
    source_worker_id,
    agency_source_code,
    business_unit_source_code,
    workplace_source_code,
    payment_date,
    posting_date,
    payment_category_raw,
    payment_status_raw,
    payment_amount,
    recovery_amount,
    gst_amount,
    financial_year,
    source_system,
    extract_date,
    reporting_period,
    source_file_name,
    source_sheet_name,
    source_row_number,
    load_status
)
SELECT
    source_payment_id,
    source_claim_id,
    claim_number,
    source_worker_id,
    agency_source_code,
    business_unit_source_code,
    workplace_source_code,
    CONVERT(NVARCHAR(50), payment_date, 23),
    CONVERT(NVARCHAR(50), posting_date, 23),
    payment_category_raw,
    payment_status_raw,
    CAST(payment_amount AS NVARCHAR(50)),
    CAST(recovery_amount AS NVARCHAR(50)),
    CAST(gst_amount AS NVARCHAR(50)),
    financial_year,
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
        ROW_NUMBER() OVER (
            ORDER BY source_payment_id, source_claim_id, payment_date
        ) AS generated_source_row_number
    FROM raw.src_claim_payments
) AS source_rows
WHERE NOT EXISTS (
    SELECT 1
    FROM raw.claim_payments AS existing
    WHERE existing.source_file_name = source_rows.source_file_name
      AND existing.source_row_number = source_rows.generated_source_row_number
);
GO

SELECT 'raw.incident_extract' AS table_name, COUNT(*) AS row_count
FROM raw.incident_extract
UNION ALL
SELECT 'raw.claims_extract', COUNT(*)
FROM raw.claims_extract
UNION ALL
SELECT 'raw.claim_status_history', COUNT(*)
FROM raw.claim_status_history
UNION ALL
SELECT 'raw.injury_management_cases', COUNT(*)
FROM raw.injury_management_cases
UNION ALL
SELECT 'raw.claim_payments', COUNT(*)
FROM raw.claim_payments;
GO

IF OBJECT_ID('raw.src_incident_extract', 'SN') IS NOT NULL
    DROP SYNONYM raw.src_incident_extract;

IF OBJECT_ID('raw.src_claims_extract', 'SN') IS NOT NULL
    DROP SYNONYM raw.src_claims_extract;

IF OBJECT_ID('raw.src_claim_status_history', 'SN') IS NOT NULL
    DROP SYNONYM raw.src_claim_status_history;

IF OBJECT_ID('raw.src_injury_management_cases', 'SN') IS NOT NULL
    DROP SYNONYM raw.src_injury_management_cases;

IF OBJECT_ID('raw.src_claim_payments', 'SN') IS NOT NULL
    DROP SYNONYM raw.src_claim_payments;
GO
