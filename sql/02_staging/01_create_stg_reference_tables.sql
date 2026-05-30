USE WorkersCompReporting;
GO

/*
    Staging reference and workforce tables.

    Purpose:
    - convert raw text fields into typed SQL fields;
    - attach SQL-created entity keys from map.*_key_map tables;
    - preserve raw_record_id and load_batch_id for lineage;
    - keep source identifiers for audit, but prepare staging for key-based joins.
*/

IF OBJECT_ID('stg.agencies_workplaces_reference', 'U') IS NOT NULL
    DROP TABLE stg.agencies_workplaces_reference;
GO

CREATE TABLE stg.agencies_workplaces_reference (
    agency_key INT NULL,
    business_unit_key INT NULL,
    workplace_key INT NULL,

    raw_record_id BIGINT NOT NULL,
    load_batch_id INT NULL,

    agency_source_code NVARCHAR(50) NULL,
    agency_reporting_name NVARCHAR(250) NULL,
    business_unit_source_code NVARCHAR(50) NULL,
    business_unit_reporting_name NVARCHAR(250) NULL,
    workplace_source_code NVARCHAR(50) NULL,
    workplace_reporting_name NVARCHAR(250) NULL,
    workplace_type NVARCHAR(100) NULL,
    workplace_region NVARCHAR(100) NULL,

    active_from_date DATE NULL,
    active_to_date DATE NULL,

    source_system NVARCHAR(200) NULL,
    extract_date DATE NULL,
    reporting_period NVARCHAR(20) NULL,
    source_file_name NVARCHAR(260) NULL,
    loaded_at DATETIME2(0) NULL
);
GO

IF OBJECT_ID('stg.worker_reference', 'U') IS NOT NULL
    DROP TABLE stg.worker_reference;
GO

CREATE TABLE stg.worker_reference (
    worker_key INT NULL,
    agency_key INT NULL,
    business_unit_key INT NULL,
    workplace_key INT NULL,

    raw_record_id BIGINT NOT NULL,
    load_batch_id INT NULL,

    source_worker_id NVARCHAR(50) NULL,
    source_worker_id_duplicate_flag BIT NOT NULL,
    employee_number NVARCHAR(50) NULL,
    worker_surrogate_id NVARCHAR(50) NULL,

    agency_source_code NVARCHAR(50) NULL,
    business_unit_source_code NVARCHAR(50) NULL,
    workplace_source_code NVARCHAR(50) NULL,

    employment_type NVARCHAR(100) NULL,
    fte_fraction DECIMAL(5, 2) NULL,
    worker_start_date DATE NULL,
    worker_end_date DATE NULL,
    date_of_birth_year INT NULL,
    gender NVARCHAR(50) NULL,

    source_system NVARCHAR(200) NULL,
    extract_date DATE NULL,
    reporting_period NVARCHAR(20) NULL,
    source_file_name NVARCHAR(260) NULL,
    loaded_at DATETIME2(0) NULL
);
GO

IF OBJECT_ID('stg.hr_fte_reference', 'U') IS NOT NULL
    DROP TABLE stg.hr_fte_reference;
GO

CREATE TABLE stg.hr_fte_reference (
    agency_key INT NULL,
    business_unit_key INT NULL,
    workplace_key INT NULL,

    raw_record_id BIGINT NOT NULL,
    load_batch_id INT NULL,

    source_fte_id NVARCHAR(50) NULL,
    financial_year NVARCHAR(20) NULL,
    period NVARCHAR(20) NULL,

    agency_source_code NVARCHAR(50) NULL,
    business_unit_source_code NVARCHAR(50) NULL,
    workplace_source_code NVARCHAR(50) NULL,

    headcount INT NULL,
    fte DECIMAL(10, 2) NULL,

    source_system NVARCHAR(200) NULL,
    extract_date DATE NULL,
    reporting_period NVARCHAR(20) NULL,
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


INSERT INTO stg.agencies_workplaces_reference (
    agency_key,
    business_unit_key,
    workplace_key,

    raw_record_id,
    load_batch_id,

    agency_source_code,
    agency_reporting_name,
    business_unit_source_code,
    business_unit_reporting_name,
    workplace_source_code,
    workplace_reporting_name,
    workplace_type,
    workplace_region,

    active_from_date,
    active_to_date,

    source_system,
    extract_date,
    reporting_period,
    source_file_name,
    loaded_at
)
SELECT
    ak.agency_key,
    buk.business_unit_key,
    wpk.workplace_key,

    r.raw_record_id,
    r.load_batch_id,

    r.agency_source_code,
    r.agency_reporting_name,
    r.business_unit_source_code,
    r.business_unit_reporting_name,
    r.workplace_source_code,
    r.workplace_reporting_name,
    r.workplace_type,
    r.workplace_region,

    TRY_CONVERT(DATE, r.active_from_date) AS active_from_date,
    TRY_CONVERT(DATE, r.active_to_date) AS active_to_date,

    r.source_system,
    TRY_CONVERT(DATE, r.extract_date) AS extract_date,
    r.reporting_period,
    r.source_file_name,
    r.loaded_at
FROM raw.agencies_workplaces_reference AS r
LEFT JOIN map.agency_key_map AS ak
    ON r.agency_source_code = ak.agency_source_code
LEFT JOIN map.business_unit_key_map AS buk
    ON r.agency_source_code = buk.agency_source_code
   AND r.business_unit_source_code = buk.business_unit_source_code
LEFT JOIN map.workplace_key_map AS wpk
    ON r.workplace_source_code = wpk.workplace_source_code
WHERE r.load_batch_id = @load_batch_id;



WITH worker_duplicate_counts AS (
    SELECT
        load_batch_id,
        source_worker_id,
        COUNT(*) AS duplicate_count
    FROM raw.worker_reference
    WHERE load_batch_id = @load_batch_id
      AND source_worker_id IS NOT NULL
    GROUP BY
        load_batch_id,
        source_worker_id
)
INSERT INTO stg.worker_reference (
    worker_key,
    agency_key,
    business_unit_key,
    workplace_key,

    raw_record_id,
    load_batch_id,

    source_worker_id,
    source_worker_id_duplicate_flag,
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
    loaded_at
)
SELECT
    wk.worker_key,
    ak.agency_key,
    buk.business_unit_key,
    wpk.workplace_key,

    r.raw_record_id,
    r.load_batch_id,

    r.source_worker_id,
    CASE
        WHEN COALESCE(wdc.duplicate_count, 0) > 1 THEN 1
        ELSE 0
    END AS source_worker_id_duplicate_flag,
    r.employee_number,
    r.worker_surrogate_id,

    r.agency_source_code,
    r.business_unit_source_code,
    r.workplace_source_code,

    r.employment_type,
    TRY_CONVERT(DECIMAL(5, 2), r.fte_fraction) AS fte_fraction,
    TRY_CONVERT(DATE, r.worker_start_date) AS worker_start_date,
    TRY_CONVERT(DATE, r.worker_end_date) AS worker_end_date,
    TRY_CONVERT(INT, r.date_of_birth_year) AS date_of_birth_year,
    r.gender,

    r.source_system,
    TRY_CONVERT(DATE, r.extract_date) AS extract_date,
    r.reporting_period,
    r.source_file_name,
    r.loaded_at
FROM raw.worker_reference AS r
LEFT JOIN map.worker_key_map AS wk
    ON r.source_worker_id = wk.source_worker_id
LEFT JOIN map.agency_key_map AS ak
    ON r.agency_source_code = ak.agency_source_code
LEFT JOIN map.business_unit_key_map AS buk
    ON r.agency_source_code = buk.agency_source_code
   AND r.business_unit_source_code = buk.business_unit_source_code
LEFT JOIN map.workplace_key_map AS wpk
    ON r.workplace_source_code = wpk.workplace_source_code
LEFT JOIN worker_duplicate_counts AS wdc
    ON r.load_batch_id = wdc.load_batch_id
   AND r.source_worker_id = wdc.source_worker_id
WHERE r.load_batch_id = @load_batch_id;



INSERT INTO stg.hr_fte_reference (
    agency_key,
    business_unit_key,
    workplace_key,

    raw_record_id,
    load_batch_id,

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
    loaded_at
)
SELECT
    ak.agency_key,
    buk.business_unit_key,
    wpk.workplace_key,

    r.raw_record_id,
    r.load_batch_id,

    r.source_fte_id,
    r.financial_year,
    r.period,

    r.agency_source_code,
    r.business_unit_source_code,
    r.workplace_source_code,

    TRY_CONVERT(INT, r.headcount) AS headcount,
    TRY_CONVERT(DECIMAL(10, 2), r.fte) AS fte,

    r.source_system,
    TRY_CONVERT(DATE, r.extract_date) AS extract_date,
    r.reporting_period,
    r.source_file_name,
    r.loaded_at
FROM raw.hr_fte_reference AS r
LEFT JOIN map.agency_key_map AS ak
    ON r.agency_source_code = ak.agency_source_code
LEFT JOIN map.business_unit_key_map AS buk
    ON r.agency_source_code = buk.agency_source_code
   AND r.business_unit_source_code = buk.business_unit_source_code
LEFT JOIN map.workplace_key_map AS wpk
    ON r.workplace_source_code = wpk.workplace_source_code
WHERE r.load_batch_id = @load_batch_id;
GO


SELECT 'stg.agencies_workplaces_reference' AS table_name, COUNT(*) AS row_count
FROM stg.agencies_workplaces_reference
UNION ALL
SELECT 'stg.worker_reference', COUNT(*)
FROM stg.worker_reference
UNION ALL
SELECT 'stg.hr_fte_reference', COUNT(*)
FROM stg.hr_fte_reference;
GO

SELECT
    'stg.agencies_workplaces_reference missing agency_key' AS check_name,
    COUNT(*) AS issue_count
FROM stg.agencies_workplaces_reference
WHERE agency_key IS NULL
UNION ALL
SELECT
    'stg.agencies_workplaces_reference missing business_unit_key',
    COUNT(*)
FROM stg.agencies_workplaces_reference
WHERE business_unit_key IS NULL
UNION ALL
SELECT
    'stg.agencies_workplaces_reference missing workplace_key',
    COUNT(*)
FROM stg.agencies_workplaces_reference
WHERE workplace_key IS NULL
UNION ALL
SELECT
    'stg.worker_reference missing worker_key',
    COUNT(*)
FROM stg.worker_reference
WHERE worker_key IS NULL
UNION ALL
SELECT
    'stg.worker_reference missing workplace_key',
    COUNT(*)
FROM stg.worker_reference
WHERE workplace_key IS NULL
UNION ALL
SELECT
    'stg.hr_fte_reference missing workplace_key',
    COUNT(*)
FROM stg.hr_fte_reference
WHERE workplace_key IS NULL;
GO

SELECT
    h.workplace_key,
    h.agency_source_code,
    h.business_unit_source_code,
    h.workplace_source_code,
    h.headcount AS official_headcount,
    h.fte AS official_fte,
    COUNT(w.worker_key) AS worker_reference_headcount,
    SUM(w.fte_fraction) AS worker_reference_fte,
    h.headcount - COUNT(w.worker_key) AS headcount_variance,
    h.fte - SUM(w.fte_fraction) AS fte_variance
FROM stg.hr_fte_reference AS h
LEFT JOIN stg.worker_reference AS w
    ON h.workplace_key = w.workplace_key
GROUP BY
    h.workplace_key,
    h.agency_source_code,
    h.business_unit_source_code,
    h.workplace_source_code,
    h.headcount,
    h.fte
HAVING
    h.headcount <> COUNT(w.worker_key)
    OR ABS(h.fte - SUM(w.fte_fraction)) > 0.01
ORDER BY
    h.agency_source_code,
    h.business_unit_source_code,
    h.workplace_source_code;
GO

