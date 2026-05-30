USE WorkersCompReporting;
GO

/*
    Staging operational tables.

    Purpose:
    - convert raw operational extracts into typed SQL fields;
    - attach SQL-created entity keys from map.*_key_map tables;
    - preserve raw identifiers and business numbers for controlled lineage;
    - prepare incidents, claims, status history, injury management, and payments
      for integration and reporting.
*/

IF OBJECT_ID('stg.incident_extract', 'U') IS NOT NULL
    DROP TABLE stg.incident_extract;
GO

CREATE TABLE stg.incident_extract (
    incident_key INT NULL,
    worker_key INT NULL,
    agency_key INT NULL,
    business_unit_key INT NULL,
    workplace_key INT NULL,

    raw_record_id BIGINT NOT NULL,
    load_batch_id INT NULL,

    source_incident_id NVARCHAR(50) NULL,
    source_incident_id_duplicate_flag BIT NOT NULL,
    incident_number NVARCHAR(50) NULL,
    source_worker_id NVARCHAR(50) NULL,

    agency_source_code NVARCHAR(50) NULL,
    business_unit_source_code NVARCHAR(50) NULL,
    workplace_source_code NVARCHAR(50) NULL,

    incident_date DATE NULL,
    incident_reported_date DATE NULL,

    injury_type_raw NVARCHAR(150) NULL,
    injury_mechanism_raw NVARCHAR(150) NULL,
    psychological_physical_flag NVARCHAR(50) NULL,
    serious_incident_flag BIT NULL,
    lost_time_flag BIT NULL,
    initial_days_lost INT NULL,
    incident_status_raw NVARCHAR(100) NULL,

    source_system NVARCHAR(200) NULL,
    extract_date DATE NULL,
    reporting_period NVARCHAR(20) NULL,
    source_file_name NVARCHAR(260) NULL,
    loaded_at DATETIME2(0) NULL
);
GO

IF OBJECT_ID('stg.claims_extract', 'U') IS NOT NULL
    DROP TABLE stg.claims_extract;
GO

CREATE TABLE stg.claims_extract (
    claim_key INT NULL,
    incident_key INT NULL,
    worker_key INT NULL,
    agency_key INT NULL,
    business_unit_key INT NULL,
    workplace_key INT NULL,

    raw_record_id BIGINT NOT NULL,
    load_batch_id INT NULL,

    source_claim_id NVARCHAR(50) NULL,
    source_claim_id_duplicate_flag BIT NOT NULL,
    claim_number NVARCHAR(50) NULL,
    source_incident_id NVARCHAR(50) NULL,
    source_worker_id NVARCHAR(50) NULL,

    agency_source_code NVARCHAR(50) NULL,
    business_unit_source_code NVARCHAR(50) NULL,
    workplace_source_code NVARCHAR(50) NULL,

    claim_lodgement_date DATE NULL,
    claim_accepted_date DATE NULL,
    claim_closed_date DATE NULL,

    claim_status_raw NVARCHAR(100) NULL,
    claim_type_raw NVARCHAR(100) NULL,
    liability_status_raw NVARCHAR(100) NULL,

    injury_type_raw NVARCHAR(150) NULL,
    psychological_physical_flag NVARCHAR(50) NULL,
    lost_time_flag BIT NULL,
    days_lost_to_date INT NULL,

    source_system NVARCHAR(200) NULL,
    extract_date DATE NULL,
    reporting_period NVARCHAR(20) NULL,
    source_file_name NVARCHAR(260) NULL,
    loaded_at DATETIME2(0) NULL
);
GO


IF OBJECT_ID('stg.claim_status_history', 'U') IS NOT NULL
    DROP TABLE stg.claim_status_history;
GO

CREATE TABLE stg.claim_status_history (
    claim_status_history_key INT NULL,
    claim_key INT NULL,

    raw_record_id BIGINT NOT NULL,
    load_batch_id INT NULL,

    source_claim_status_history_id NVARCHAR(50) NULL,
    source_claim_id NVARCHAR(50) NULL,
    claim_number NVARCHAR(50) NULL,

    status_effective_date DATE NULL,
    claim_status_raw NVARCHAR(100) NULL,
    status_reason_raw NVARCHAR(250) NULL,

    source_system NVARCHAR(200) NULL,
    extract_date DATE NULL,
    reporting_period NVARCHAR(20) NULL,
    source_file_name NVARCHAR(260) NULL,
    loaded_at DATETIME2(0) NULL
);
GO

IF OBJECT_ID('stg.injury_management_cases', 'U') IS NOT NULL
    DROP TABLE stg.injury_management_cases;
GO

CREATE TABLE stg.injury_management_cases (
    case_key INT NULL,
    incident_key INT NULL,
    claim_key INT NULL,
    worker_key INT NULL,
    agency_key INT NULL,
    business_unit_key INT NULL,
    workplace_key INT NULL,

    raw_record_id BIGINT NOT NULL,
    load_batch_id INT NULL,

    source_case_id NVARCHAR(50) NULL,
    case_number NVARCHAR(50) NULL,
    source_incident_id NVARCHAR(50) NULL,
    source_claim_id NVARCHAR(50) NULL,
    source_worker_id NVARCHAR(50) NULL,

    agency_source_code NVARCHAR(50) NULL,
    business_unit_source_code NVARCHAR(50) NULL,
    workplace_source_code NVARCHAR(50) NULL,

    case_open_date DATE NULL,
    case_close_date DATE NULL,
    case_status_raw NVARCHAR(100) NULL,
    case_type_raw NVARCHAR(100) NULL,

    initial_contact_date DATE NULL,
    return_to_work_plan_required_flag BIT NULL,
    return_to_work_plan_start_date DATE NULL,
    return_to_work_goal_date DATE NULL,
    actual_return_to_work_date DATE NULL,

    capacity_status_raw NVARCHAR(100) NULL,
    suitable_duties_flag BIT NULL,
    days_lost_to_date INT NULL,

    case_review_due_date DATE NULL,
    case_review_completed_date DATE NULL,

    source_system NVARCHAR(200) NULL,
    extract_date DATE NULL,
    reporting_period NVARCHAR(20) NULL,
    source_file_name NVARCHAR(260) NULL,
    loaded_at DATETIME2(0) NULL
);
GO

IF OBJECT_ID('stg.claim_payments', 'U') IS NOT NULL
    DROP TABLE stg.claim_payments;
GO

CREATE TABLE stg.claim_payments (
    payment_key INT NULL,
    claim_key INT NULL,
    worker_key INT NULL,
    agency_key INT NULL,
    business_unit_key INT NULL,
    workplace_key INT NULL,

    raw_record_id BIGINT NOT NULL,
    load_batch_id INT NULL,

    source_payment_id NVARCHAR(50) NULL,

    -- Flags whether the source payment ID appears more than once in the raw extract.
    source_payment_id_duplicate_flag BIT NOT NULL,

    -- Sequence within duplicated source payment IDs.
    -- 1 = retained row for reconciliation; >1 = duplicate extra row.
    source_payment_id_duplicate_sequence_number INT NULL,

    -- Controls whether this payment row should be included in payment-to-ledger reconciliation.
    payment_reconciliation_include_flag BIT NOT NULL,

    source_claim_id NVARCHAR(50) NULL,


    claim_number NVARCHAR(50) NULL,
    source_worker_id NVARCHAR(50) NULL,

    agency_source_code NVARCHAR(50) NULL,
    business_unit_source_code NVARCHAR(50) NULL,
    workplace_source_code NVARCHAR(50) NULL,

    payment_date DATE NULL,
    posting_date DATE NULL,

    payment_category_raw NVARCHAR(150) NULL,
    payment_status_raw NVARCHAR(100) NULL,

    payment_amount DECIMAL(18, 2) NULL,
    recovery_amount DECIMAL(18, 2) NULL,
    gst_amount DECIMAL(18, 2) NULL,

    financial_year NVARCHAR(20) NULL,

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


WITH incident_duplicate_counts AS (
    SELECT
        load_batch_id,
        source_incident_id,
        COUNT(*) AS duplicate_count
    FROM raw.incident_extract
    WHERE load_batch_id = @load_batch_id
      AND source_incident_id IS NOT NULL
    GROUP BY
        load_batch_id,
        source_incident_id
)
INSERT INTO stg.incident_extract (
    incident_key,
    worker_key,
    agency_key,
    business_unit_key,
    workplace_key,

    raw_record_id,
    load_batch_id,

    source_incident_id,
    source_incident_id_duplicate_flag,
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
    loaded_at
)
SELECT
    ik.incident_key,
    wk.worker_key,
    ak.agency_key,
    buk.business_unit_key,
    wpk.workplace_key,

    r.raw_record_id,
    r.load_batch_id,

    r.source_incident_id,
    CASE
        WHEN COALESCE(idc.duplicate_count, 0) > 1 THEN 1
        ELSE 0
    END AS source_incident_id_duplicate_flag,
    r.incident_number,
    r.source_worker_id,

    r.agency_source_code,
    r.business_unit_source_code,
    r.workplace_source_code,

    TRY_CONVERT(DATE, r.incident_date) AS incident_date,
    TRY_CONVERT(DATE, r.incident_reported_date) AS incident_reported_date,

    r.injury_type_raw,
    r.injury_mechanism_raw,
    r.psychological_physical_flag,
    TRY_CONVERT(BIT, r.serious_incident_flag) AS serious_incident_flag,
    TRY_CONVERT(BIT, r.lost_time_flag) AS lost_time_flag,
    TRY_CONVERT(INT, r.initial_days_lost) AS initial_days_lost,
    r.incident_status_raw,

    r.source_system,
    TRY_CONVERT(DATE, r.extract_date) AS extract_date,
    r.reporting_period,
    r.source_file_name,
    r.loaded_at
FROM raw.incident_extract AS r
LEFT JOIN map.incident_key_map AS ik
    ON r.source_incident_id = ik.source_incident_id
LEFT JOIN map.worker_key_map AS wk
    ON r.source_worker_id = wk.source_worker_id
LEFT JOIN map.agency_key_map AS ak
    ON r.agency_source_code = ak.agency_source_code
LEFT JOIN map.business_unit_key_map AS buk
    ON r.agency_source_code = buk.agency_source_code
   AND r.business_unit_source_code = buk.business_unit_source_code
LEFT JOIN map.workplace_key_map AS wpk
    ON r.workplace_source_code = wpk.workplace_source_code
LEFT JOIN incident_duplicate_counts AS idc
    ON r.load_batch_id = idc.load_batch_id
   AND r.source_incident_id = idc.source_incident_id
WHERE r.load_batch_id = @load_batch_id;


WITH claim_duplicate_counts AS (
    SELECT
        load_batch_id,
        source_claim_id,
        COUNT(*) AS duplicate_count
    FROM raw.claims_extract
    WHERE load_batch_id = @load_batch_id
      AND source_claim_id IS NOT NULL
    GROUP BY
        load_batch_id,
        source_claim_id
)
INSERT INTO stg.claims_extract (
    claim_key,
    incident_key,
    worker_key,
    agency_key,
    business_unit_key,
    workplace_key,

    raw_record_id,
    load_batch_id,

    source_claim_id,
    source_claim_id_duplicate_flag,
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
    loaded_at
)
SELECT
    ck.claim_key,
    ik.incident_key,
    wk.worker_key,
    ak.agency_key,
    buk.business_unit_key,
    wpk.workplace_key,

    r.raw_record_id,
    r.load_batch_id,

    r.source_claim_id,
    CASE
        WHEN COALESCE(cdc.duplicate_count, 0) > 1 THEN 1
        ELSE 0
    END AS source_claim_id_duplicate_flag,
    r.claim_number,
    r.source_incident_id,
    r.source_worker_id,

    r.agency_source_code,
    r.business_unit_source_code,
    r.workplace_source_code,

    TRY_CONVERT(DATE, r.claim_lodgement_date) AS claim_lodgement_date,
    TRY_CONVERT(DATE, r.claim_accepted_date) AS claim_accepted_date,
    TRY_CONVERT(DATE, r.claim_closed_date) AS claim_closed_date,

    r.claim_status_raw,
    r.claim_type_raw,
    r.liability_status_raw,

    r.injury_type_raw,
    r.psychological_physical_flag,
    TRY_CONVERT(BIT, r.lost_time_flag) AS lost_time_flag,
    TRY_CONVERT(INT, r.days_lost_to_date) AS days_lost_to_date,

    r.source_system,
    TRY_CONVERT(DATE, r.extract_date) AS extract_date,
    r.reporting_period,
    r.source_file_name,
    r.loaded_at
FROM raw.claims_extract AS r
LEFT JOIN map.claim_key_map AS ck
    ON r.source_claim_id = ck.source_claim_id
LEFT JOIN map.incident_key_map AS ik
    ON r.source_incident_id = ik.source_incident_id
LEFT JOIN map.worker_key_map AS wk
    ON r.source_worker_id = wk.source_worker_id
LEFT JOIN map.agency_key_map AS ak
    ON r.agency_source_code = ak.agency_source_code
LEFT JOIN map.business_unit_key_map AS buk
    ON r.agency_source_code = buk.agency_source_code
   AND r.business_unit_source_code = buk.business_unit_source_code
LEFT JOIN map.workplace_key_map AS wpk
    ON r.workplace_source_code = wpk.workplace_source_code
LEFT JOIN claim_duplicate_counts AS cdc
    ON r.load_batch_id = cdc.load_batch_id
   AND r.source_claim_id = cdc.source_claim_id
WHERE r.load_batch_id = @load_batch_id;


INSERT INTO stg.claim_status_history (
    claim_status_history_key,
    claim_key,

    raw_record_id,
    load_batch_id,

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
    loaded_at
)
SELECT
    hkm.claim_status_history_key,
    ck.claim_key,

    r.raw_record_id,
    r.load_batch_id,

    r.source_claim_status_history_id,
    r.source_claim_id,
    r.claim_number,

    TRY_CONVERT(DATE, r.status_effective_date) AS status_effective_date,
    r.claim_status_raw,
    r.status_reason_raw,

    r.source_system,
    TRY_CONVERT(DATE, r.extract_date) AS extract_date,
    r.reporting_period,
    r.source_file_name,
    r.loaded_at
FROM raw.claim_status_history AS r
LEFT JOIN map.claim_status_history_key_map AS hkm
    ON r.raw_record_id = hkm.raw_status_history_record_id
LEFT JOIN map.claim_key_map AS ck
    ON r.source_claim_id = ck.source_claim_id
WHERE r.load_batch_id = @load_batch_id;


INSERT INTO stg.injury_management_cases (
    case_key,
    incident_key,
    claim_key,
    worker_key,
    agency_key,
    business_unit_key,
    workplace_key,

    raw_record_id,
    load_batch_id,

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
    loaded_at
)
SELECT
    ckm.case_key,
    ik.incident_key,
    ck.claim_key,
    wk.worker_key,
    ak.agency_key,
    buk.business_unit_key,
    wpk.workplace_key,

    r.raw_record_id,
    r.load_batch_id,

    r.source_case_id,
    r.case_number,
    r.source_incident_id,
    r.source_claim_id,
    r.source_worker_id,

    r.agency_source_code,
    r.business_unit_source_code,
    r.workplace_source_code,

    TRY_CONVERT(DATE, r.case_open_date) AS case_open_date,
    TRY_CONVERT(DATE, r.case_close_date) AS case_close_date,
    r.case_status_raw,
    r.case_type_raw,

    TRY_CONVERT(DATE, r.initial_contact_date) AS initial_contact_date,
    TRY_CONVERT(BIT, r.return_to_work_plan_required_flag) AS return_to_work_plan_required_flag,
    TRY_CONVERT(DATE, r.return_to_work_plan_start_date) AS return_to_work_plan_start_date,
    TRY_CONVERT(DATE, r.return_to_work_goal_date) AS return_to_work_goal_date,
    TRY_CONVERT(DATE, r.actual_return_to_work_date) AS actual_return_to_work_date,

    r.capacity_status_raw,
    TRY_CONVERT(BIT, r.suitable_duties_flag) AS suitable_duties_flag,
    TRY_CONVERT(INT, r.days_lost_to_date) AS days_lost_to_date,

    TRY_CONVERT(DATE, r.case_review_due_date) AS case_review_due_date,
    TRY_CONVERT(DATE, r.case_review_completed_date) AS case_review_completed_date,

    r.source_system,
    TRY_CONVERT(DATE, r.extract_date) AS extract_date,
    r.reporting_period,
    r.source_file_name,
    r.loaded_at
FROM raw.injury_management_cases AS r
LEFT JOIN map.injury_management_case_key_map AS ckm
    ON r.source_case_id = ckm.source_case_id
LEFT JOIN map.incident_key_map AS ik
    ON r.source_incident_id = ik.source_incident_id
LEFT JOIN map.claim_key_map AS ck
    ON r.source_claim_id = ck.source_claim_id
LEFT JOIN map.worker_key_map AS wk
    ON r.source_worker_id = wk.source_worker_id
LEFT JOIN map.agency_key_map AS ak
    ON r.agency_source_code = ak.agency_source_code
LEFT JOIN map.business_unit_key_map AS buk
    ON r.agency_source_code = buk.agency_source_code
   AND r.business_unit_source_code = buk.business_unit_source_code
LEFT JOIN map.workplace_key_map AS wpk
    ON r.workplace_source_code = wpk.workplace_source_code
WHERE r.load_batch_id = @load_batch_id;


WITH payment_duplicate_profile AS (
    SELECT
        raw_record_id,
        load_batch_id,
        source_payment_id,

        COUNT(*) OVER (
            PARTITION BY load_batch_id, source_payment_id
        ) AS duplicate_count,

        ROW_NUMBER() OVER (
            PARTITION BY load_batch_id, source_payment_id
            ORDER BY raw_record_id
        ) AS duplicate_sequence_number
    FROM raw.claim_payments
    WHERE load_batch_id = @load_batch_id
)
INSERT INTO stg.claim_payments (
    payment_key,
    claim_key,
    worker_key,
    agency_key,
    business_unit_key,
    workplace_key,

    raw_record_id,
    load_batch_id,

    source_payment_id,
    source_payment_id_duplicate_flag,
    source_payment_id_duplicate_sequence_number,
    payment_reconciliation_include_flag,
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
    loaded_at
)
SELECT
    pkm.payment_key,
    ck.claim_key,
    wk.worker_key,
    ak.agency_key,
    buk.business_unit_key,
    wpk.workplace_key,

    r.raw_record_id,
    r.load_batch_id,

    r.source_payment_id,

    CASE
        WHEN r.source_payment_id IS NOT NULL
            AND COALESCE(pdp.duplicate_count, 0) > 1
        THEN 1
        ELSE 0
    END AS source_payment_id_duplicate_flag,

    CASE
        WHEN r.source_payment_id IS NULL THEN NULL
        ELSE pdp.duplicate_sequence_number
    END AS source_payment_id_duplicate_sequence_number,

    CASE
        WHEN r.source_payment_id IS NULL THEN 1
        WHEN COALESCE(pdp.duplicate_count, 0) <= 1 THEN 1
        WHEN pdp.duplicate_sequence_number = 1 THEN 1
        ELSE 0
    END AS payment_reconciliation_include_flag,

    r.source_claim_id,

    r.claim_number,
    r.source_worker_id,

    r.agency_source_code,
    r.business_unit_source_code,
    r.workplace_source_code,

    TRY_CONVERT(DATE, r.payment_date) AS payment_date,
    TRY_CONVERT(DATE, r.posting_date) AS posting_date,

    r.payment_category_raw,
    r.payment_status_raw,

    TRY_CONVERT(DECIMAL(18, 2), r.payment_amount) AS payment_amount,
    TRY_CONVERT(DECIMAL(18, 2), r.recovery_amount) AS recovery_amount,
    TRY_CONVERT(DECIMAL(18, 2), r.gst_amount) AS gst_amount,

    r.financial_year,

    r.source_system,
    TRY_CONVERT(DATE, r.extract_date) AS extract_date,
    r.reporting_period,
    r.source_file_name,
    r.loaded_at
FROM raw.claim_payments AS r
LEFT JOIN map.payment_key_map AS pkm
    ON r.raw_record_id = pkm.raw_payment_record_id
LEFT JOIN map.claim_key_map AS ck
    ON r.source_claim_id = ck.source_claim_id
LEFT JOIN map.worker_key_map AS wk
    ON r.source_worker_id = wk.source_worker_id
LEFT JOIN map.agency_key_map AS ak
    ON r.agency_source_code = ak.agency_source_code
LEFT JOIN map.business_unit_key_map AS buk
    ON r.agency_source_code = buk.agency_source_code
   AND r.business_unit_source_code = buk.business_unit_source_code
LEFT JOIN map.workplace_key_map AS wpk
    ON r.workplace_source_code = wpk.workplace_source_code
LEFT JOIN payment_duplicate_profile AS pdp
    ON r.raw_record_id = pdp.raw_record_id
WHERE r.load_batch_id = @load_batch_id;
GO





SELECT 'stg.incident_extract' AS table_name, COUNT(*) AS row_count
FROM stg.incident_extract
UNION ALL
SELECT 'stg.claims_extract', COUNT(*)
FROM stg.claims_extract
UNION ALL
SELECT 'stg.claim_status_history', COUNT(*)
FROM stg.claim_status_history
UNION ALL
SELECT 'stg.injury_management_cases', COUNT(*)
FROM stg.injury_management_cases
UNION ALL
SELECT 'stg.claim_payments', COUNT(*)
FROM stg.claim_payments;
GO

SELECT
    'stg.incident_extract missing incident_key' AS check_name,
    COUNT(*) AS issue_count
FROM stg.incident_extract
WHERE incident_key IS NULL
UNION ALL
SELECT
    'stg.incident_extract missing worker_key',
    COUNT(*)
FROM stg.incident_extract
WHERE worker_key IS NULL
UNION ALL
SELECT
    'stg.incident_extract missing workplace_key',
    COUNT(*)
FROM stg.incident_extract
WHERE workplace_key IS NULL
UNION ALL
SELECT
    'stg.claims_extract missing claim_key',
    COUNT(*)
FROM stg.claims_extract
WHERE claim_key IS NULL
UNION ALL
SELECT
    'stg.claims_extract missing incident_key',
    COUNT(*)
FROM stg.claims_extract
WHERE incident_key IS NULL
UNION ALL
SELECT
    'stg.claims_extract missing worker_key',
    COUNT(*)
FROM stg.claims_extract
WHERE worker_key IS NULL
UNION ALL
SELECT
    'stg.claims_extract missing workplace_key',
    COUNT(*)
FROM stg.claims_extract
WHERE workplace_key IS NULL
UNION ALL
SELECT
    'stg.claim_status_history missing claim_status_history_key',
    COUNT(*)
FROM stg.claim_status_history
WHERE claim_status_history_key IS NULL
UNION ALL
SELECT
    'stg.claim_status_history missing claim_key',
    COUNT(*)
FROM stg.claim_status_history
WHERE claim_key IS NULL
UNION ALL
SELECT
    'stg.injury_management_cases missing case_key',
    COUNT(*)
FROM stg.injury_management_cases
WHERE case_key IS NULL
UNION ALL
SELECT
    'stg.injury_management_cases missing claim_key',
    COUNT(*)
FROM stg.injury_management_cases
WHERE claim_key IS NULL
UNION ALL
SELECT
    'stg.injury_management_cases missing worker_key',
    COUNT(*)
FROM stg.injury_management_cases
WHERE worker_key IS NULL
UNION ALL
SELECT
    'stg.claim_payments missing payment_key',
    COUNT(*)
FROM stg.claim_payments
WHERE payment_key IS NULL
UNION ALL
SELECT
    'stg.claim_payments missing claim_key',
    COUNT(*)
FROM stg.claim_payments
WHERE claim_key IS NULL
UNION ALL
SELECT
    'stg.claim_payments missing worker_key',
    COUNT(*)
FROM stg.claim_payments
WHERE worker_key IS NULL;
GO

SELECT
    payment_category_raw,
    COUNT(*) AS row_count,
    SUM(payment_amount) AS gross_payment_amount,
    SUM(recovery_amount) AS recovery_amount,
    SUM(payment_amount - recovery_amount) AS net_payment_amount
FROM stg.claim_payments
GROUP BY payment_category_raw
ORDER BY payment_category_raw;
GO
