USE WorkersCompReporting;
GO

/*
    Raw reference and workforce tables.

    These tables preserve the source-shaped Excel extract values and add load
    metadata used for custody, traceability, and row count reconciliation.
    Most source fields are stored as NVARCHAR in the raw layer. Data type
    conversion happens later in the stg schema.
*/

IF OBJECT_ID('raw.agencies_workplaces_reference', 'U') IS NULL
BEGIN
    CREATE TABLE raw.agencies_workplaces_reference (
        raw_record_id BIGINT IDENTITY(1,1) NOT NULL PRIMARY KEY,

        agency_source_code NVARCHAR(50) NULL,
        agency_name_raw NVARCHAR(250) NULL,
        agency_reporting_name NVARCHAR(250) NULL,
        business_unit_source_code NVARCHAR(50) NULL,
        business_unit_name_raw NVARCHAR(250) NULL,
        business_unit_reporting_name NVARCHAR(250) NULL,
        workplace_source_code NVARCHAR(50) NULL,
        workplace_name_raw NVARCHAR(250) NULL,
        workplace_reporting_name NVARCHAR(250) NULL,
        workplace_type NVARCHAR(100) NULL,
        workplace_region NVARCHAR(100) NULL,
        active_from_date NVARCHAR(50) NULL,
        active_to_date NVARCHAR(50) NULL,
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

IF OBJECT_ID('raw.worker_reference', 'U') IS NULL
BEGIN
    CREATE TABLE raw.worker_reference (
        raw_record_id BIGINT IDENTITY(1,1) NOT NULL PRIMARY KEY,

        source_worker_id NVARCHAR(50) NULL,
        employee_number NVARCHAR(50) NULL,
        worker_surrogate_id NVARCHAR(50) NULL,
        agency_source_code NVARCHAR(50) NULL,
        business_unit_source_code NVARCHAR(50) NULL,
        workplace_source_code NVARCHAR(50) NULL,
        employment_type NVARCHAR(100) NULL,
        fte_fraction NVARCHAR(50) NULL,
        worker_start_date NVARCHAR(50) NULL,
        worker_end_date NVARCHAR(50) NULL,
        date_of_birth_year NVARCHAR(50) NULL,
        gender NVARCHAR(50) NULL,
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

IF OBJECT_ID('raw.hr_fte_reference', 'U') IS NULL
BEGIN
    CREATE TABLE raw.hr_fte_reference (
        raw_record_id BIGINT IDENTITY(1,1) NOT NULL PRIMARY KEY,

        source_fte_id NVARCHAR(50) NULL,
        financial_year NVARCHAR(20) NULL,
        period NVARCHAR(20) NULL,
        agency_source_code NVARCHAR(50) NULL,
        business_unit_source_code NVARCHAR(50) NULL,
        workplace_source_code NVARCHAR(50) NULL,
        headcount NVARCHAR(50) NULL,
        fte NVARCHAR(50) NULL,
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
      'agencies_workplaces_reference',
      'worker_reference',
      'hr_fte_reference'
)
ORDER BY t.name;
GO

DECLARE @reporting_period NVARCHAR(20) = '2025-06';
DECLARE @extract_date DATE = '2025-07-03';
DECLARE @reporting_period_token NVARCHAR(10) = REPLACE(@reporting_period, '-', '');
DECLARE @extract_date_token NVARCHAR(10) = FORMAT(@extract_date, 'yyyyMMdd');
DECLARE @sql NVARCHAR(MAX);

IF OBJECT_ID('raw.src_agencies_workplaces_reference', 'SN') IS NOT NULL
    DROP SYNONYM raw.src_agencies_workplaces_reference;

SET @sql = N'CREATE SYNONYM raw.src_agencies_workplaces_reference FOR raw.'
    + QUOTENAME(N'agencies_workplaces_reference_' + @reporting_period_token + N'_' + @extract_date_token);
EXEC sys.sp_executesql @sql;

IF OBJECT_ID('raw.src_worker_reference', 'SN') IS NOT NULL
    DROP SYNONYM raw.src_worker_reference;

SET @sql = N'CREATE SYNONYM raw.src_worker_reference FOR raw.'
    + QUOTENAME(N'worker_reference_' + @reporting_period_token + N'_' + @extract_date_token);
EXEC sys.sp_executesql @sql;

IF OBJECT_ID('raw.src_hr_fte_reference', 'SN') IS NOT NULL
    DROP SYNONYM raw.src_hr_fte_reference;

SET @sql = N'CREATE SYNONYM raw.src_hr_fte_reference FOR raw.'
    + QUOTENAME(N'hr_fte_reference_' + @reporting_period_token + N'_' + @extract_date_token);
EXEC sys.sp_executesql @sql;
GO

INSERT INTO raw.agencies_workplaces_reference (
    agency_source_code,
    agency_name_raw,
    agency_reporting_name,
    business_unit_source_code,
    business_unit_name_raw,
    business_unit_reporting_name,
    workplace_source_code,
    workplace_name_raw,
    workplace_reporting_name,
    workplace_type,
    workplace_region,
    active_from_date,
    active_to_date,
    source_system,
    extract_date,
    reporting_period,
    source_file_name,
    source_sheet_name,
    source_row_number,
    load_status
)
SELECT
    agency_source_code,
    agency_name_raw,
    agency_reporting_name,
    business_unit_source_code,
    business_unit_name_raw,
    business_unit_reporting_name,
    workplace_source_code,
    workplace_name_raw,
    workplace_reporting_name,
    workplace_type,
    workplace_region,
    CONVERT(NVARCHAR(50), active_from_date, 23),
    CONVERT(NVARCHAR(50), active_to_date, 23),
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
            ORDER BY agency_source_code, business_unit_source_code, workplace_source_code
        ) AS generated_source_row_number
    FROM raw.src_agencies_workplaces_reference
) AS source_rows
WHERE NOT EXISTS (
    SELECT 1
    FROM raw.agencies_workplaces_reference AS existing
    WHERE existing.source_file_name = source_rows.source_file_name
      AND existing.source_row_number = source_rows.generated_source_row_number
);
GO

INSERT INTO raw.worker_reference (
    source_worker_id,
    employee_number,
    worker_surrogate_id,
    agency_source_code,
    business_unit_source_code,
    workplace_source_code,
    employment_type,
    fte_fraction,
    worker_start_date,
    worker_end_date,
    date_of_birth_year,
    gender,
    source_system,
    extract_date,
    reporting_period,
    source_file_name,
    source_sheet_name,
    source_row_number,
    load_status
)
SELECT
    source_worker_id,
    employee_number,
    worker_surrogate_id,
    agency_source_code,
    business_unit_source_code,
    workplace_source_code,
    employment_type,
    CAST(fte_fraction AS NVARCHAR(50)),
    CONVERT(NVARCHAR(50), worker_start_date, 23),
    CONVERT(NVARCHAR(50), worker_end_date, 23),
    CAST(date_of_birth_year AS NVARCHAR(50)),
    gender,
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
        ROW_NUMBER() OVER (ORDER BY source_worker_id) AS generated_source_row_number
    FROM raw.src_worker_reference
) AS source_rows
WHERE NOT EXISTS (
    SELECT 1
    FROM raw.worker_reference AS existing
    WHERE existing.source_file_name = source_rows.source_file_name
      AND existing.source_row_number = source_rows.generated_source_row_number
);
GO

INSERT INTO raw.hr_fte_reference (
    source_fte_id,
    financial_year,
    period,
    agency_source_code,
    business_unit_source_code,
    workplace_source_code,
    headcount,
    fte,
    source_system,
    extract_date,
    reporting_period,
    source_file_name,
    source_sheet_name,
    source_row_number,
    load_status
)
SELECT
    source_fte_id,
    financial_year,
    period,
    agency_source_code,
    business_unit_source_code,
    workplace_source_code,
    CAST(headcount AS NVARCHAR(50)),
    CAST(fte AS NVARCHAR(50)),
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
        ROW_NUMBER() OVER (ORDER BY source_fte_id) AS generated_source_row_number
    FROM raw.src_hr_fte_reference
) AS source_rows
WHERE NOT EXISTS (
    SELECT 1
    FROM raw.hr_fte_reference AS existing
    WHERE existing.source_file_name = source_rows.source_file_name
      AND existing.source_row_number = source_rows.generated_source_row_number
);
GO

SELECT 'raw.agencies_workplaces_reference' AS table_name, COUNT(*) AS row_count
FROM raw.agencies_workplaces_reference
UNION ALL
SELECT 'raw.worker_reference', COUNT(*)
FROM raw.worker_reference
UNION ALL
SELECT 'raw.hr_fte_reference', COUNT(*)
FROM raw.hr_fte_reference;

IF OBJECT_ID('raw.src_agencies_workplaces_reference', 'SN') IS NOT NULL
    DROP SYNONYM raw.src_agencies_workplaces_reference;

IF OBJECT_ID('raw.src_worker_reference', 'SN') IS NOT NULL
    DROP SYNONYM raw.src_worker_reference;

IF OBJECT_ID('raw.src_hr_fte_reference', 'SN') IS NOT NULL
    DROP SYNONYM raw.src_hr_fte_reference;
GO
