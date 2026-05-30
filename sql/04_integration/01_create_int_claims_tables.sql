USE WorkersCompReporting;
GO

/*
    Conformed claims tables.

    Purpose:
    - create reporting-ready claim entities from staging tables;
    - use SQL-generated keys instead of raw source IDs for joins;
    - apply controlled classification mappings;
    - preserve source lineage fields needed for audit and investigation;
    - avoid carrying direct worker identifiers into reporting-ready tables.
*/

IF OBJECT_ID('int.claims', 'U') IS NOT NULL
    DROP TABLE int.claims;
GO

CREATE TABLE int.claims (
    claim_key INT NOT NULL PRIMARY KEY,
    incident_key INT NULL,
    worker_key INT NULL,
    agency_key INT NULL,
    business_unit_key INT NULL,
    workplace_key INT NULL,

    claim_lodgement_date DATE NULL,
    claim_accepted_date DATE NULL,
    claim_closed_date DATE NULL,
    claim_age_days INT NULL,

    claim_status_raw NVARCHAR(100) NULL,
    claim_status_reporting NVARCHAR(150) NULL,
    claim_status_group NVARCHAR(150) NULL,

    claim_type_raw NVARCHAR(100) NULL,
    claim_type_reporting NVARCHAR(150) NULL,
    claim_type_group NVARCHAR(150) NULL,

    liability_status_raw NVARCHAR(100) NULL,
    liability_status_reporting NVARCHAR(150) NULL,
    liability_status_group NVARCHAR(150) NULL,

    injury_type_raw NVARCHAR(150) NULL,
    injury_type_reporting NVARCHAR(150) NULL,
    injury_type_group NVARCHAR(150) NULL,

    psychological_physical_flag_raw NVARCHAR(50) NULL,
    psychological_physical_flag_reporting NVARCHAR(150) NULL,
    psychological_physical_group NVARCHAR(150) NULL,

    lost_time_flag BIT NULL,
    days_lost_to_date INT NULL,

    source_claim_id_duplicate_flag BIT NOT NULL,
    classification_review_required_flag BIT NOT NULL DEFAULT 0,

    source_system NVARCHAR(200) NULL,
    extract_date DATE NULL,
    reporting_period NVARCHAR(20) NULL,
    source_file_name NVARCHAR(260) NULL,
    raw_record_id BIGINT NULL,
    load_batch_id INT NULL,
    loaded_at DATETIME2(0) NULL
);
GO

SELECT
    s.name AS schema_name,
    t.name AS table_name
FROM sys.tables AS t
INNER JOIN sys.schemas AS s
    ON t.schema_id = s.schema_id
WHERE s.name = 'int'
  AND t.name = 'claims';
GO


/*
    Populate int.claims.

    This applies controlled classification mappings for claim status, claim type,
    liability status, injury type, and psychological/physical grouping.
*/

INSERT INTO int.claims (
    claim_key,
    incident_key,
    worker_key,
    agency_key,
    business_unit_key,
    workplace_key,

    claim_lodgement_date,
    claim_accepted_date,
    claim_closed_date,
    claim_age_days,

    claim_status_raw,
    claim_status_reporting,
    claim_status_group,

    claim_type_raw,
    claim_type_reporting,
    claim_type_group,

    liability_status_raw,
    liability_status_reporting,
    liability_status_group,

    injury_type_raw,
    injury_type_reporting,
    injury_type_group,

    psychological_physical_flag_raw,
    psychological_physical_flag_reporting,
    psychological_physical_group,

    lost_time_flag,
    days_lost_to_date,

    source_claim_id_duplicate_flag,
    classification_review_required_flag,

    source_system,
    extract_date,
    reporting_period,
    source_file_name,
    raw_record_id,
    load_batch_id,
    loaded_at
)
SELECT
    c.claim_key,
    c.incident_key,
    c.worker_key,
    c.agency_key,
    c.business_unit_key,
    c.workplace_key,

    c.claim_lodgement_date,
    c.claim_accepted_date,
    c.claim_closed_date,
    CASE
        WHEN c.claim_lodgement_date IS NULL THEN NULL
        WHEN c.claim_closed_date IS NOT NULL THEN DATEDIFF(DAY, c.claim_lodgement_date, c.claim_closed_date)
        WHEN c.extract_date IS NOT NULL THEN DATEDIFF(DAY, c.claim_lodgement_date, c.extract_date)
        ELSE NULL
    END AS claim_age_days,

    c.claim_status_raw,
    claim_status_map.reporting_value AS claim_status_reporting,
    claim_status_map.reporting_group AS claim_status_group,

    c.claim_type_raw,
    claim_type_map.reporting_value AS claim_type_reporting,
    claim_type_map.reporting_group AS claim_type_group,

    c.liability_status_raw,
    liability_status_map.reporting_value AS liability_status_reporting,
    liability_status_map.reporting_group AS liability_status_group,

    c.injury_type_raw,
    injury_type_map.reporting_value AS injury_type_reporting,
    injury_type_map.reporting_group AS injury_type_group,

    c.psychological_physical_flag,
    psych_flag_map.reporting_value AS psychological_physical_flag_reporting,
    psych_flag_map.reporting_group AS psychological_physical_group,

    c.lost_time_flag,
    c.days_lost_to_date,

    c.source_claim_id_duplicate_flag,
    CASE
        WHEN ISNULL(claim_status_map.review_required_flag, 1) = 1 THEN 1
        WHEN ISNULL(claim_type_map.review_required_flag, 1) = 1 THEN 1
        WHEN ISNULL(liability_status_map.review_required_flag, 1) = 1 THEN 1
        WHEN ISNULL(injury_type_map.review_required_flag, 1) = 1 THEN 1
        WHEN ISNULL(psych_flag_map.review_required_flag, 1) = 1 THEN 1
        ELSE 0
    END AS classification_review_required_flag,

    c.source_system,
    c.extract_date,
    c.reporting_period,
    c.source_file_name,
    c.raw_record_id,
    c.load_batch_id,
    c.loaded_at
FROM stg.claims_extract AS c
LEFT JOIN map.operational_classification_map AS claim_status_map
    ON claim_status_map.source_domain = 'claim_status'
    AND claim_status_map.source_value = c.claim_status_raw
LEFT JOIN map.operational_classification_map AS claim_type_map
    ON claim_type_map.source_domain = 'claim_type'
    AND claim_type_map.source_value = c.claim_type_raw
LEFT JOIN map.operational_classification_map AS liability_status_map
    ON liability_status_map.source_domain = 'liability_status'
    AND liability_status_map.source_value = c.liability_status_raw
LEFT JOIN map.operational_classification_map AS injury_type_map
    ON injury_type_map.source_domain = 'injury_type'
    AND injury_type_map.source_value = c.injury_type_raw
LEFT JOIN map.operational_classification_map AS psych_flag_map
    ON psych_flag_map.source_domain = 'psychological_physical_flag'
    AND psych_flag_map.source_value = c.psychological_physical_flag
WHERE c.claim_key IS NOT NULL;
GO

SELECT
    'int.claims' AS table_name,
    COUNT(*) AS row_count
FROM int.claims;
GO

SELECT
    claim_status_reporting,
    claim_type_reporting,
    liability_status_reporting,
    COUNT(*) AS claim_count
FROM int.claims
GROUP BY
    claim_status_reporting,
    claim_type_reporting,
    liability_status_reporting
ORDER BY
    claim_status_reporting,
    claim_type_reporting,
    liability_status_reporting;
GO


/*
    Validate int.claims.
*/

SELECT
    'int.claims row count' AS check_name,
    COUNT(*) AS check_value
FROM int.claims

UNION ALL

SELECT
    'stg.claims_extract row count with claim_key',
    COUNT(*)
FROM stg.claims_extract
WHERE claim_key IS NOT NULL

UNION ALL

SELECT
    'missing claim_status_reporting',
    COUNT(*)
FROM int.claims
WHERE claim_status_reporting IS NULL

UNION ALL

SELECT
    'missing claim_type_reporting',
    COUNT(*)
FROM int.claims
WHERE claim_type_reporting IS NULL

UNION ALL

SELECT
    'missing liability_status_reporting',
    COUNT(*)
FROM int.claims
WHERE liability_status_reporting IS NULL

UNION ALL

SELECT
    'missing injury_type_reporting',
    COUNT(*)
FROM int.claims
WHERE injury_type_reporting IS NULL

UNION ALL

SELECT
    'missing psychological_physical_flag_reporting',
    COUNT(*)
FROM int.claims
WHERE psychological_physical_flag_reporting IS NULL

UNION ALL

SELECT
    'classification review required rows',
    COUNT(*)
FROM int.claims
WHERE classification_review_required_flag = 1

UNION ALL

SELECT
    'negative claim age rows',
    COUNT(*)
FROM int.claims
WHERE claim_age_days < 0;
GO

SELECT
    injury_type_raw,
    injury_type_reporting,
    injury_type_group,
    classification_review_required_flag,
    COUNT(*) AS claim_count
FROM int.claims
GROUP BY
    injury_type_raw,
    injury_type_reporting,
    injury_type_group,
    classification_review_required_flag
ORDER BY
    classification_review_required_flag DESC,
    injury_type_raw;
GO



/*
    Create int.incidents.

    Conformed incident table for operational reporting and claim linkage.
    Direct worker source identifiers are excluded; worker_key is retained.
*/

IF OBJECT_ID('int.incidents', 'U') IS NOT NULL
    DROP TABLE int.incidents;
GO

CREATE TABLE int.incidents (
    incident_key INT NOT NULL PRIMARY KEY,
    worker_key INT NULL,
    agency_key INT NULL,
    business_unit_key INT NULL,
    workplace_key INT NULL,

    incident_date DATE NULL,
    incident_reported_date DATE NULL,
    report_lag_days INT NULL,

    injury_type_raw NVARCHAR(150) NULL,
    injury_type_reporting NVARCHAR(150) NULL,
    injury_type_group NVARCHAR(150) NULL,

    psychological_physical_flag_raw NVARCHAR(50) NULL,
    psychological_physical_flag_reporting NVARCHAR(150) NULL,
    psychological_physical_group NVARCHAR(150) NULL,

    incident_status_raw NVARCHAR(100) NULL,
    incident_status_reporting NVARCHAR(150) NULL,
    incident_status_group NVARCHAR(150) NULL,

    serious_incident_flag BIT NULL,
    lost_time_flag BIT NULL,
    initial_days_lost INT NULL,

    source_incident_id_duplicate_flag BIT NOT NULL,
    classification_review_required_flag BIT NOT NULL DEFAULT 0,

    source_system NVARCHAR(200) NULL,
    extract_date DATE NULL,
    reporting_period NVARCHAR(20) NULL,
    source_file_name NVARCHAR(260) NULL,
    raw_record_id BIGINT NULL,
    load_batch_id INT NULL,
    loaded_at DATETIME2(0) NULL
);
GO

/*
    Populate int.incidents.

    Applies controlled injury, psychological/physical, and incident status
    mappings. Direct source worker identifiers are excluded.
*/

INSERT INTO int.incidents (
    incident_key,
    worker_key,
    agency_key,
    business_unit_key,
    workplace_key,

    incident_date,
    incident_reported_date,
    report_lag_days,

    injury_type_raw,
    injury_type_reporting,
    injury_type_group,

    psychological_physical_flag_raw,
    psychological_physical_flag_reporting,
    psychological_physical_group,

    incident_status_raw,
    incident_status_reporting,
    incident_status_group,

    serious_incident_flag,
    lost_time_flag,
    initial_days_lost,

    source_incident_id_duplicate_flag,
    classification_review_required_flag,

    source_system,
    extract_date,
    reporting_period,
    source_file_name,
    raw_record_id,
    load_batch_id,
    loaded_at
)
SELECT
    i.incident_key,
    i.worker_key,
    i.agency_key,
    i.business_unit_key,
    i.workplace_key,

    i.incident_date,
    i.incident_reported_date,
    CASE
        WHEN i.incident_date IS NULL OR i.incident_reported_date IS NULL THEN NULL
        ELSE DATEDIFF(DAY, i.incident_date, i.incident_reported_date)
    END AS report_lag_days,

    i.injury_type_raw,
    injury_type_map.reporting_value AS injury_type_reporting,
    injury_type_map.reporting_group AS injury_type_group,

    i.psychological_physical_flag,
    psych_flag_map.reporting_value AS psychological_physical_flag_reporting,
    psych_flag_map.reporting_group AS psychological_physical_group,

    i.incident_status_raw,
    incident_status_map.reporting_value AS incident_status_reporting,
    incident_status_map.reporting_group AS incident_status_group,

    i.serious_incident_flag,
    i.lost_time_flag,
    i.initial_days_lost,

    i.source_incident_id_duplicate_flag,
    CASE
        WHEN ISNULL(injury_type_map.review_required_flag, 1) = 1 THEN 1
        WHEN ISNULL(psych_flag_map.review_required_flag, 1) = 1 THEN 1
        WHEN ISNULL(incident_status_map.review_required_flag, 1) = 1 THEN 1
        ELSE 0
    END AS classification_review_required_flag,

    i.source_system,
    i.extract_date,
    i.reporting_period,
    i.source_file_name,
    i.raw_record_id,
    i.load_batch_id,
    i.loaded_at
FROM stg.incident_extract AS i
LEFT JOIN map.operational_classification_map AS injury_type_map
    ON injury_type_map.source_domain = 'injury_type'
    AND injury_type_map.source_value = i.injury_type_raw
LEFT JOIN map.operational_classification_map AS psych_flag_map
    ON psych_flag_map.source_domain = 'psychological_physical_flag'
    AND psych_flag_map.source_value = i.psychological_physical_flag
LEFT JOIN map.operational_classification_map AS incident_status_map
    ON incident_status_map.source_domain = 'incident_status'
    AND incident_status_map.source_value = i.incident_status_raw
WHERE i.incident_key IS NOT NULL;
GO

SELECT
    'int.incidents' AS table_name,
    COUNT(*) AS row_count
FROM int.incidents;
GO


/*
    Validate int.incidents.
*/

SELECT
    'int.incidents row count' AS check_name,
    COUNT(*) AS check_value
FROM int.incidents

UNION ALL

SELECT
    'stg.incident_extract row count with incident_key',
    COUNT(*)
FROM stg.incident_extract
WHERE incident_key IS NOT NULL

UNION ALL

SELECT
    'missing injury_type_reporting',
    COUNT(*)
FROM int.incidents
WHERE injury_type_reporting IS NULL

UNION ALL

SELECT
    'missing psychological_physical_flag_reporting',
    COUNT(*)
FROM int.incidents
WHERE psychological_physical_flag_reporting IS NULL

UNION ALL

SELECT
    'missing incident_status_reporting',
    COUNT(*)
FROM int.incidents
WHERE incident_status_reporting IS NULL

UNION ALL

SELECT
    'classification review required rows',
    COUNT(*)
FROM int.incidents
WHERE classification_review_required_flag = 1

UNION ALL

SELECT
    'negative report lag rows',
    COUNT(*)
FROM int.incidents
WHERE report_lag_days < 0

UNION ALL

SELECT
    'missing workplace_key rows',
    COUNT(*)
FROM int.incidents
WHERE workplace_key IS NULL;
GO

SELECT
    injury_type_raw,
    injury_type_reporting,
    injury_type_group,
    classification_review_required_flag,
    COUNT(*) AS incident_count
FROM int.incidents
GROUP BY
    injury_type_raw,
    injury_type_reporting,
    injury_type_group,
    classification_review_required_flag
ORDER BY
    classification_review_required_flag DESC,
    injury_type_raw;
GO


/*
    Create int.claim_status_history.

    Conformed claim status history table for lifecycle analysis.
    Claim status values are mapped to controlled reporting classifications.
*/

IF OBJECT_ID('int.claim_status_history', 'U') IS NOT NULL
    DROP TABLE int.claim_status_history;
GO

CREATE TABLE int.claim_status_history (
    claim_status_history_key INT NOT NULL PRIMARY KEY,
    claim_key INT NOT NULL,

    status_effective_date DATE NULL,
    claim_status_raw NVARCHAR(100) NULL,
    claim_status_reporting NVARCHAR(150) NULL,
    claim_status_group NVARCHAR(150) NULL,
    status_reason_raw NVARCHAR(250) NULL,

    classification_review_required_flag BIT NOT NULL DEFAULT 0,

    source_system NVARCHAR(200) NULL,
    extract_date DATE NULL,
    reporting_period NVARCHAR(20) NULL,
    source_file_name NVARCHAR(260) NULL,
    raw_record_id BIGINT NULL,
    load_batch_id INT NULL,
    loaded_at DATETIME2(0) NULL
);
GO

INSERT INTO int.claim_status_history (
    claim_status_history_key,
    claim_key,

    status_effective_date,
    claim_status_raw,
    claim_status_reporting,
    claim_status_group,
    status_reason_raw,

    classification_review_required_flag,

    source_system,
    extract_date,
    reporting_period,
    source_file_name,
    raw_record_id,
    load_batch_id,
    loaded_at
)
SELECT
    h.claim_status_history_key,
    h.claim_key,

    h.status_effective_date,
    h.claim_status_raw,
    claim_status_map.reporting_value AS claim_status_reporting,
    claim_status_map.reporting_group AS claim_status_group,
    h.status_reason_raw,

    CASE
        WHEN ISNULL(claim_status_map.review_required_flag, 1) = 1 THEN 1
        ELSE 0
    END AS classification_review_required_flag,

    h.source_system,
    h.extract_date,
    h.reporting_period,
    h.source_file_name,
    h.raw_record_id,
    h.load_batch_id,
    h.loaded_at
FROM stg.claim_status_history AS h
LEFT JOIN map.operational_classification_map AS claim_status_map
    ON claim_status_map.source_domain = 'claim_status'
    AND claim_status_map.source_value = h.claim_status_raw
WHERE h.claim_status_history_key IS NOT NULL
  AND h.claim_key IS NOT NULL;
GO

SELECT
    'int.claim_status_history' AS table_name,
    COUNT(*) AS row_count
FROM int.claim_status_history;
GO


/*
    Validate int.claim_status_history.
*/

SELECT
    'int.claim_status_history row count' AS check_name,
    COUNT(*) AS check_value
FROM int.claim_status_history

UNION ALL

SELECT
    'stg.claim_status_history row count with keys',
    COUNT(*)
FROM stg.claim_status_history
WHERE claim_status_history_key IS NOT NULL
  AND claim_key IS NOT NULL

UNION ALL

SELECT
    'missing claim_status_reporting',
    COUNT(*)
FROM int.claim_status_history
WHERE claim_status_reporting IS NULL

UNION ALL

SELECT
    'classification review required rows',
    COUNT(*)
FROM int.claim_status_history
WHERE classification_review_required_flag = 1

UNION ALL

SELECT
    'status rows missing claim in int.claims',
    COUNT(*)
FROM int.claim_status_history AS h
LEFT JOIN int.claims AS c
    ON h.claim_key = c.claim_key
WHERE c.claim_key IS NULL

UNION ALL

SELECT
    'status effective date after extract date',
    COUNT(*)
FROM int.claim_status_history
WHERE status_effective_date > extract_date;
GO

SELECT
    claim_status_raw,
    claim_status_reporting,
    claim_status_group,
    COUNT(*) AS status_row_count
FROM int.claim_status_history
GROUP BY
    claim_status_raw,
    claim_status_reporting,
    claim_status_group
ORDER BY
    claim_status_group,
    claim_status_reporting;
GO


/*
    Create int.injury_management_cases.

    Conformed injury management table for return-to-work and performance reporting.
    Direct source worker identifiers are excluded; worker_key is retained.
*/

IF OBJECT_ID('int.injury_management_cases', 'U') IS NOT NULL
    DROP TABLE int.injury_management_cases;
GO

CREATE TABLE int.injury_management_cases (
    case_key INT NOT NULL PRIMARY KEY,
    incident_key INT NULL,
    claim_key INT NULL,
    worker_key INT NULL,
    agency_key INT NULL,
    business_unit_key INT NULL,
    workplace_key INT NULL,

    case_open_date DATE NULL,
    case_close_date DATE NULL,
    case_duration_days INT NULL,

    case_status_raw NVARCHAR(100) NULL,
    case_status_reporting NVARCHAR(150) NULL,
    case_status_group NVARCHAR(150) NULL,

    case_type_raw NVARCHAR(100) NULL,
    case_type_reporting NVARCHAR(150) NULL,
    case_type_group NVARCHAR(150) NULL,

    initial_contact_date DATE NULL,
    days_to_initial_contact INT NULL,

    return_to_work_plan_required_flag BIT NULL,
    return_to_work_plan_start_date DATE NULL,
    return_to_work_goal_date DATE NULL,
    actual_return_to_work_date DATE NULL,
    return_to_work_achieved_flag BIT NULL,

    capacity_status_raw NVARCHAR(100) NULL,
    suitable_duties_flag BIT NULL,
    days_lost_to_date INT NULL,

    case_review_due_date DATE NULL,
    case_review_completed_date DATE NULL,
    review_completed_flag BIT NULL,

    classification_review_required_flag BIT NOT NULL DEFAULT 0,

    source_system NVARCHAR(200) NULL,
    extract_date DATE NULL,
    reporting_period NVARCHAR(20) NULL,
    source_file_name NVARCHAR(260) NULL,
    raw_record_id BIGINT NULL,
    load_batch_id INT NULL,
    loaded_at DATETIME2(0) NULL
);
GO

INSERT INTO int.injury_management_cases (
    case_key,
    incident_key,
    claim_key,
    worker_key,
    agency_key,
    business_unit_key,
    workplace_key,

    case_open_date,
    case_close_date,
    case_duration_days,

    case_status_raw,
    case_status_reporting,
    case_status_group,

    case_type_raw,
    case_type_reporting,
    case_type_group,

    initial_contact_date,
    days_to_initial_contact,

    return_to_work_plan_required_flag,
    return_to_work_plan_start_date,
    return_to_work_goal_date,
    actual_return_to_work_date,
    return_to_work_achieved_flag,

    capacity_status_raw,
    suitable_duties_flag,
    days_lost_to_date,

    case_review_due_date,
    case_review_completed_date,
    review_completed_flag,

    classification_review_required_flag,

    source_system,
    extract_date,
    reporting_period,
    source_file_name,
    raw_record_id,
    load_batch_id,
    loaded_at
)
SELECT
    im.case_key,
    im.incident_key,
    im.claim_key,
    im.worker_key,
    im.agency_key,
    im.business_unit_key,
    im.workplace_key,

    im.case_open_date,
    im.case_close_date,
    CASE
        WHEN im.case_open_date IS NULL THEN NULL
        WHEN im.case_close_date IS NOT NULL THEN DATEDIFF(DAY, im.case_open_date, im.case_close_date)
        WHEN im.extract_date IS NOT NULL THEN DATEDIFF(DAY, im.case_open_date, im.extract_date)
        ELSE NULL
    END AS case_duration_days,

    im.case_status_raw,
    im.case_status_raw AS case_status_reporting,
    im.case_status_raw AS case_status_group,

    im.case_type_raw,
    im.case_type_raw AS case_type_reporting,
    im.case_type_raw AS case_type_group,

    im.initial_contact_date,
    CASE
        WHEN im.case_open_date IS NULL OR im.initial_contact_date IS NULL THEN NULL
        ELSE DATEDIFF(DAY, im.case_open_date, im.initial_contact_date)
    END AS days_to_initial_contact,

    im.return_to_work_plan_required_flag,
    im.return_to_work_plan_start_date,
    im.return_to_work_goal_date,
    im.actual_return_to_work_date,
    CASE
        WHEN im.actual_return_to_work_date IS NOT NULL THEN 1
        ELSE 0
    END AS return_to_work_achieved_flag,

    im.capacity_status_raw,
    im.suitable_duties_flag,
    im.days_lost_to_date,

    im.case_review_due_date,
    im.case_review_completed_date,
    CASE
        WHEN im.case_review_completed_date IS NOT NULL THEN 1
        ELSE 0
    END AS review_completed_flag,

    0 AS classification_review_required_flag,

    im.source_system,
    im.extract_date,
    im.reporting_period,
    im.source_file_name,
    im.raw_record_id,
    im.load_batch_id,
    im.loaded_at
FROM stg.injury_management_cases AS im
WHERE im.case_key IS NOT NULL;
GO

SELECT
    'int.injury_management_cases' AS table_name,
    COUNT(*) AS row_count
FROM int.injury_management_cases;
GO


/*
    Validate int.injury_management_cases.
*/

SELECT
    'int.injury_management_cases row count' AS check_name,
    COUNT(*) AS check_value
FROM int.injury_management_cases

UNION ALL

SELECT
    'stg.injury_management_cases row count with case_key',
    COUNT(*)
FROM stg.injury_management_cases
WHERE case_key IS NOT NULL

UNION ALL

SELECT
    'cases missing claim in int.claims',
    COUNT(*)
FROM int.injury_management_cases AS im
LEFT JOIN int.claims AS c
    ON im.claim_key = c.claim_key
WHERE c.claim_key IS NULL

UNION ALL

SELECT
    'cases missing incident in int.incidents',
    COUNT(*)
FROM int.injury_management_cases AS im
LEFT JOIN int.incidents AS i
    ON im.incident_key = i.incident_key
WHERE im.incident_key IS NOT NULL
  AND i.incident_key IS NULL

UNION ALL

SELECT
    'negative case duration rows',
    COUNT(*)
FROM int.injury_management_cases
WHERE case_duration_days < 0

UNION ALL

SELECT
    'negative days to initial contact rows',
    COUNT(*)
FROM int.injury_management_cases
WHERE days_to_initial_contact < 0

UNION ALL

SELECT
    'actual RTW before case open rows',
    COUNT(*)
FROM int.injury_management_cases
WHERE actual_return_to_work_date < case_open_date

UNION ALL

SELECT
    'RTW plan required but missing start date',
    COUNT(*)
FROM int.injury_management_cases
WHERE return_to_work_plan_required_flag = 1
  AND return_to_work_plan_start_date IS NULL

UNION ALL

SELECT
    'review completed before due date',
    COUNT(*)
FROM int.injury_management_cases
WHERE case_review_completed_date < case_review_due_date;
GO

SELECT
    case_status_reporting,
    case_type_reporting,
    return_to_work_plan_required_flag,
    return_to_work_achieved_flag,
    COUNT(*) AS case_count
FROM int.injury_management_cases
GROUP BY
    case_status_reporting,
    case_type_reporting,
    return_to_work_plan_required_flag,
    return_to_work_achieved_flag
ORDER BY
    case_status_reporting,
    case_type_reporting,
    return_to_work_plan_required_flag,
    return_to_work_achieved_flag;
GO



/*
    Conformed claim payments table.

    Purpose:
    - keeps one row per payment transaction;
    - uses generated reporting keys instead of source-system worker IDs;
    - maps raw payment categories into controlled reporting groups;
    - carries duplicate source payment flags from staging;
    - calculates net payment amount for reporting and reconciliation.

    Important:
    - source_payment_id is not kept in this conformed table.
    - payment_key is the reporting-safe row identifier.
    - raw_record_id and source_file_name preserve lineage back to the raw load.
*/

IF OBJECT_ID('int.claim_payments', 'U') IS NOT NULL
    DROP TABLE int.claim_payments;
GO

CREATE TABLE int.claim_payments (
    payment_key INT NOT NULL PRIMARY KEY,
    claim_key INT NULL,
    worker_key INT NULL,
    agency_key INT NULL,
    business_unit_key INT NULL,
    workplace_key INT NULL,

    raw_record_id BIGINT NOT NULL,
    load_batch_id INT NULL,

    payment_date DATE NULL,
    posting_date DATE NULL,
    posting_lag_days INT NULL,

    payment_category_raw NVARCHAR(150) NULL,
    payment_category_reporting NVARCHAR(100) NULL,
    payment_category_group NVARCHAR(100) NULL,
    claims_expense_note_line NVARCHAR(150) NULL,

    payment_status_raw NVARCHAR(100) NULL,
    payment_status_reporting NVARCHAR(100) NULL,

    payment_amount DECIMAL(18, 2) NULL,
    recovery_amount DECIMAL(18, 2) NULL,
    gst_amount DECIMAL(18, 2) NULL,
    net_payment_amount DECIMAL(18, 2) NULL,
    claim_cost_amount DECIMAL(18, 2) NULL,

    financial_year NVARCHAR(20) NULL,

    source_payment_id_duplicate_flag BIT NOT NULL,
    source_payment_id_duplicate_sequence_number INT NULL,
    payment_reconciliation_include_flag BIT NOT NULL,

    payment_category_review_required_flag BIT NOT NULL,

    classification_review_required_flag BIT NOT NULL,

    payment_before_claim_lodgement_flag BIT NOT NULL,
    posting_before_payment_flag BIT NOT NULL,

    source_system NVARCHAR(200) NULL,
    extract_date DATE NULL,
    reporting_period NVARCHAR(20) NULL,
    source_file_name NVARCHAR(260) NULL,
    loaded_at DATETIME2(0) NULL
);
GO

INSERT INTO int.claim_payments (
    payment_key,
    claim_key,
    worker_key,
    agency_key,
    business_unit_key,
    workplace_key,

    raw_record_id,
    load_batch_id,

    payment_date,
    posting_date,
    posting_lag_days,

    payment_category_raw,
    payment_category_reporting,
    payment_category_group,
    claims_expense_note_line,

    payment_status_raw,
    payment_status_reporting,

    payment_amount,
    recovery_amount,
    gst_amount,
    net_payment_amount,
    claim_cost_amount,

    financial_year,

    source_payment_id_duplicate_flag,
    source_payment_id_duplicate_sequence_number,
    payment_reconciliation_include_flag,

    payment_category_review_required_flag,
    classification_review_required_flag,

    payment_before_claim_lodgement_flag,
    posting_before_payment_flag,

    source_system,
    extract_date,
    reporting_period,
    source_file_name,
    loaded_at
)
SELECT
    p.payment_key,
    p.claim_key,
    p.worker_key,
    p.agency_key,
    p.business_unit_key,
    p.workplace_key,

    p.raw_record_id,
    p.load_batch_id,

    p.payment_date,
    p.posting_date,
    DATEDIFF(DAY, p.payment_date, p.posting_date) AS posting_lag_days,

    p.payment_category_raw,
    pcm.reporting_payment_category,
    pcm.payment_category_group,
    pcm.claims_expense_note_line,

    p.payment_status_raw,
    p.payment_status_raw AS payment_status_reporting,

    p.payment_amount,
    p.recovery_amount,
    p.gst_amount,
    p.payment_amount - p.recovery_amount AS net_payment_amount,

    -- include_in_claim_cost_flag means: should this payment category be counted in claims cost reporting?
    -- claim_cost_amount =
    -- net_payment_amount if include_in_claim_cost_flag = 1
    -- 0                  if include_in_claim_cost_flag = 0
    CASE
        WHEN pcm.include_in_claim_cost_flag = 1
        THEN p.payment_amount - p.recovery_amount
        ELSE 0
    END AS claim_cost_amount,

    p.financial_year,

    p.source_payment_id_duplicate_flag,
    p.source_payment_id_duplicate_sequence_number,
    p.payment_reconciliation_include_flag,

    ISNULL(pcm.review_required_flag, 1) AS payment_category_review_required_flag,

    CASE
        WHEN p.source_payment_id_duplicate_flag = 1
          OR ISNULL(pcm.review_required_flag, 1) = 1
        THEN 1
        ELSE 0
    END AS classification_review_required_flag,

    CASE
        WHEN c.claim_lodgement_date IS NOT NULL
         AND p.payment_date < c.claim_lodgement_date
        THEN 1
        ELSE 0
    END AS payment_before_claim_lodgement_flag,

    CASE
        WHEN p.posting_date < p.payment_date
        THEN 1
        ELSE 0
    END AS posting_before_payment_flag,

    p.source_system,
    p.extract_date,
    p.reporting_period,
    p.source_file_name,
    p.loaded_at
FROM stg.claim_payments AS p
LEFT JOIN int.claims AS c
    ON p.claim_key = c.claim_key
LEFT JOIN map.payment_category_map AS pcm
    ON pcm.source_domain = 'claim_payment_category'
   AND pcm.source_payment_category = p.payment_category_raw
   AND pcm.active_flag = 1  -- active mapping rules
WHERE p.payment_key IS NOT NULL;
GO


/*
    Validate int.claim_payments.
*/

SELECT
    'int.claim_payments row count' AS check_name,
    COUNT(*) AS check_value
FROM int.claim_payments

UNION ALL

SELECT
    'stg.claim_payments row count with payment_key',
    COUNT(*)
FROM stg.claim_payments
WHERE payment_key IS NOT NULL

UNION ALL

SELECT
    'payments missing claim in int.claims',
    COUNT(*)
FROM int.claim_payments AS p
LEFT JOIN int.claims AS c
    ON p.claim_key = c.claim_key
WHERE c.claim_key IS NULL

UNION ALL

SELECT
    'missing payment category reporting',
    COUNT(*)
FROM int.claim_payments
WHERE payment_category_reporting IS NULL

UNION ALL

SELECT
    'duplicate source payment flagged rows',
    COUNT(*)
FROM int.claim_payments
WHERE source_payment_id_duplicate_flag = 1

UNION ALL

SELECT
    'payment category review required rows',
    COUNT(*)
FROM int.claim_payments
WHERE payment_category_review_required_flag = 1

UNION ALL

SELECT
    'classification review required rows',
    COUNT(*)
FROM int.claim_payments
WHERE classification_review_required_flag = 1

UNION ALL

SELECT
    'payment before claim lodgement rows',
    COUNT(*)
FROM int.claim_payments
WHERE payment_before_claim_lodgement_flag = 1

UNION ALL

SELECT
    'posting before payment rows',
    COUNT(*)
FROM int.claim_payments
WHERE posting_before_payment_flag = 1;
GO

SELECT
    payment_category_raw,
    payment_category_reporting,
    payment_category_group,
    claims_expense_note_line,
    payment_category_review_required_flag,
    COUNT(*) AS payment_row_count,
    SUM(payment_amount) AS payment_amount_total,
    SUM(recovery_amount) AS recovery_amount_total,
    SUM(gst_amount) AS gst_amount_total,
    SUM(net_payment_amount) AS net_payment_amount_total,
    SUM(claim_cost_amount) AS claim_cost_amount_total
FROM int.claim_payments
GROUP BY
    payment_category_raw,
    payment_category_reporting,
    payment_category_group,
    claims_expense_note_line,
    payment_category_review_required_flag
ORDER BY
    payment_category_review_required_flag DESC,
    payment_category_reporting,
    payment_category_raw;
GO


SELECT
    source_payment_id_duplicate_flag,
    payment_reconciliation_include_flag,
    COUNT(*) AS row_count,
    SUM(payment_amount) AS payment_amount_total,
    SUM(recovery_amount) AS recovery_amount_total,
    SUM(gst_amount) AS gst_amount_total
FROM int.claim_payments
GROUP BY
    source_payment_id_duplicate_flag,
    payment_reconciliation_include_flag
ORDER BY
    source_payment_id_duplicate_flag,
    payment_reconciliation_include_flag;
GO


/*
    Purpose:
    - confirms the operational conformed tables have been created;
    - compares key row counts;
    - summarizes records that need review before curated mart reporting.
*/

SELECT
    table_name,
    row_count
FROM (
    SELECT 'int.claims' AS table_name, COUNT(*) AS row_count FROM int.claims
    UNION ALL
    SELECT 'int.incidents', COUNT(*) FROM int.incidents
    UNION ALL
    SELECT 'int.claim_status_history', COUNT(*) FROM int.claim_status_history
    UNION ALL
    SELECT 'int.injury_management_cases', COUNT(*) FROM int.injury_management_cases
    UNION ALL
    SELECT 'int.claim_payments', COUNT(*) FROM int.claim_payments
) AS row_counts
ORDER BY table_name;
GO

SELECT
    review_area,
    review_count
FROM (
    SELECT
        'Claims classification review required' AS review_area,
        COUNT(*) AS review_count
    FROM int.claims
    WHERE classification_review_required_flag = 1

    UNION ALL

    SELECT
        'Incidents classification review required',
        COUNT(*)
    FROM int.incidents
    WHERE classification_review_required_flag = 1

    UNION ALL

    SELECT
        'Incidents missing workplace key',
        COUNT(*)
    FROM int.incidents
    WHERE workplace_key IS NULL

    UNION ALL

    SELECT
        'Incidents negative report lag',
        COUNT(*)
    FROM int.incidents
    WHERE report_lag_days < 0

    UNION ALL

    SELECT
        'Payments classification review required',
        COUNT(*)
    FROM int.claim_payments
    WHERE classification_review_required_flag = 1

    UNION ALL

    SELECT
        'Payments before claim lodgement',
        COUNT(*)
    FROM int.claim_payments
    WHERE payment_before_claim_lodgement_flag = 1

    UNION ALL

    SELECT
        'Injury management classification review required',
        COUNT(*)
    FROM int.injury_management_cases
    WHERE classification_review_required_flag = 1
) AS review_summary
ORDER BY review_area;
GO

SELECT
    payment_category_reporting,
    payment_category_group,
    COUNT(*) AS payment_row_count,
    SUM(payment_amount) AS payment_amount_total,
    SUM(recovery_amount) AS recovery_amount_total,
    SUM(net_payment_amount) AS net_payment_amount_total,
    SUM(claim_cost_amount) AS claim_cost_amount_total
FROM int.claim_payments
GROUP BY
    payment_category_reporting,
    payment_category_group
ORDER BY
    payment_category_group,
    payment_category_reporting;
GO
