USE WorkersCompReporting;
GO

/*
    Claims operational mart and views.

    Purpose:
    - create a reporting-ready operational claims mart;
    - support the Power BI Operational Claims page;
    - support return-to-work and claims management reporting;
    - avoid raw source identifiers and direct worker identifiers;
    - keep generated SQL keys for traceability and joins.

    Main sources:
    - int.claims;
    - int.incidents;
    - int.injury_management_cases;
    - stg.agencies_workplaces_reference as the current organisation lookup.
*/

IF NOT EXISTS (
    SELECT 1
    FROM sys.schemas
    WHERE name = 'mart'
)
BEGIN
    -- The mart schema holds curated, privacy-aware reporting tables after the
    -- staging, integration, reconciliation, and quality-check layers.
    EXEC('CREATE SCHEMA mart');
END;
GO


-- Rebuild the operational claims mart so each run produces one clean snapshot
-- for the selected reporting period.
IF OBJECT_ID('mart.claims_operational', 'U') IS NOT NULL
    DROP TABLE mart.claims_operational;
GO

CREATE TABLE mart.claims_operational (
    claim_key INT NOT NULL PRIMARY KEY,
    incident_key INT NULL,
    agency_key INT NULL,
    business_unit_key INT NULL,
    workplace_key INT NULL,

    agency_reporting_name NVARCHAR(250) NULL,
    business_unit_reporting_name NVARCHAR(250) NULL,
    workplace_reporting_name NVARCHAR(250) NULL,
    workplace_type NVARCHAR(100) NULL,
    workplace_region NVARCHAR(100) NULL,

    claim_lodgement_date DATE NULL,
    claim_accepted_date DATE NULL,
    claim_closed_date DATE NULL,
    claim_age_days INT NULL,

    incident_date DATE NULL,
    incident_reported_date DATE NULL,
    report_lag_days INT NULL,

    claim_status_reporting NVARCHAR(150) NULL,
    claim_status_group NVARCHAR(150) NULL,
    claim_type_reporting NVARCHAR(150) NULL,
    claim_type_group NVARCHAR(150) NULL,
    liability_status_reporting NVARCHAR(150) NULL,
    liability_status_group NVARCHAR(150) NULL,

    injury_type_reporting NVARCHAR(150) NULL,
    injury_type_group NVARCHAR(150) NULL,
    psychological_physical_flag_reporting NVARCHAR(150) NULL,
    psychological_physical_group NVARCHAR(150) NULL,

    incident_status_reporting NVARCHAR(150) NULL,
    incident_status_group NVARCHAR(150) NULL,

    serious_incident_flag BIT NULL,
    lost_time_flag BIT NULL,
    days_lost_to_date INT NULL,

    injury_management_case_count INT NOT NULL,
    active_injury_management_case_count INT NOT NULL,
    return_to_work_plan_required_flag BIT NOT NULL,
    return_to_work_achieved_flag BIT NOT NULL,
    earliest_case_open_date DATE NULL,
    latest_actual_return_to_work_date DATE NULL,

    claim_classification_review_required_flag BIT NOT NULL,
    incident_classification_review_required_flag BIT NOT NULL,
    incident_missing_workplace_flag BIT NOT NULL,
    incident_negative_report_lag_flag BIT NOT NULL,

    source_system NVARCHAR(200) NULL,
    extract_date DATE NULL,
    reporting_period NVARCHAR(20) NULL,
    source_file_name NVARCHAR(260) NULL,
    load_batch_id INT NULL,
    loaded_at DATETIME2(0) NULL
);
GO


DECLARE @reporting_period NVARCHAR(20) = '2025-06';
DECLARE @load_batch_id INT;

-- Use the latest audited load batch for the reporting period, keeping the mart
-- aligned with the controlled load process rather than all historical rows.
SELECT @load_batch_id = MAX(load_batch_id)
FROM dq.load_batch
WHERE reporting_period = @reporting_period;

-- Prepare the supporting claim-level lookups: organisation attributes add
-- reporting hierarchy, and injury management cases roll up to return-to-work
-- measures at one row per claim.
WITH organisation_lookup AS (
    SELECT DISTINCT
        agency_key,
        business_unit_key,
        workplace_key,
        agency_reporting_name,
        business_unit_reporting_name,
        workplace_reporting_name,
        workplace_type,
        workplace_region
    FROM stg.agencies_workplaces_reference
    WHERE load_batch_id = @load_batch_id
),
injury_management_summary AS (
    SELECT
        claim_key,
        COUNT(*) AS injury_management_case_count,
        SUM(CASE WHEN case_status_reporting IN ('Open', 'Active', 'On Hold') THEN 1 ELSE 0 END)
            AS active_injury_management_case_count,
        MAX(CASE WHEN return_to_work_plan_required_flag = 1 THEN 1 ELSE 0 END)
            AS return_to_work_plan_required_flag,
        MAX(CASE WHEN return_to_work_achieved_flag = 1 THEN 1 ELSE 0 END)
            AS return_to_work_achieved_flag,
        MIN(case_open_date) AS earliest_case_open_date,
        MAX(actual_return_to_work_date) AS latest_actual_return_to_work_date
    FROM int.injury_management_cases
    WHERE load_batch_id = @load_batch_id
    GROUP BY
        claim_key
)
INSERT INTO mart.claims_operational (
    claim_key,
    incident_key,
    agency_key,
    business_unit_key,
    workplace_key,

    agency_reporting_name,
    business_unit_reporting_name,
    workplace_reporting_name,
    workplace_type,
    workplace_region,

    claim_lodgement_date,
    claim_accepted_date,
    claim_closed_date,
    claim_age_days,

    incident_date,
    incident_reported_date,
    report_lag_days,

    claim_status_reporting,
    claim_status_group,
    claim_type_reporting,
    claim_type_group,
    liability_status_reporting,
    liability_status_group,

    injury_type_reporting,
    injury_type_group,
    psychological_physical_flag_reporting,
    psychological_physical_group,

    incident_status_reporting,
    incident_status_group,

    serious_incident_flag,
    lost_time_flag,
    days_lost_to_date,

    injury_management_case_count,
    active_injury_management_case_count,
    return_to_work_plan_required_flag,
    return_to_work_achieved_flag,
    earliest_case_open_date,
    latest_actual_return_to_work_date,

    claim_classification_review_required_flag,
    incident_classification_review_required_flag,
    incident_missing_workplace_flag,
    incident_negative_report_lag_flag,

    source_system,
    extract_date,
    reporting_period,
    source_file_name,
    load_batch_id,
    loaded_at
)
SELECT
    c.claim_key,
    c.incident_key,
    c.agency_key,
    c.business_unit_key,
    c.workplace_key,

    o.agency_reporting_name,
    o.business_unit_reporting_name,
    o.workplace_reporting_name,
    o.workplace_type,
    o.workplace_region,

    c.claim_lodgement_date,
    c.claim_accepted_date,
    c.claim_closed_date,
    c.claim_age_days,

    i.incident_date,
    i.incident_reported_date,
    i.report_lag_days,

    c.claim_status_reporting,
    c.claim_status_group,
    c.claim_type_reporting,
    c.claim_type_group,
    c.liability_status_reporting,
    c.liability_status_group,

    c.injury_type_reporting,
    c.injury_type_group,
    c.psychological_physical_flag_reporting,
    c.psychological_physical_group,

    i.incident_status_reporting,
    i.incident_status_group,

    i.serious_incident_flag,
    c.lost_time_flag,
    c.days_lost_to_date,

    ISNULL(im.injury_management_case_count, 0),
    ISNULL(im.active_injury_management_case_count, 0),
    ISNULL(CAST(im.return_to_work_plan_required_flag AS BIT), 0),
    ISNULL(CAST(im.return_to_work_achieved_flag AS BIT), 0),
    im.earliest_case_open_date,
    im.latest_actual_return_to_work_date,

    c.classification_review_required_flag,
    ISNULL(i.classification_review_required_flag, 0),
    CASE WHEN i.workplace_key IS NULL THEN 1 ELSE 0 END,
    CASE WHEN i.report_lag_days < 0 THEN 1 ELSE 0 END,

    c.source_system,
    c.extract_date,
    c.reporting_period,
    c.source_file_name,
    c.load_batch_id,
    c.loaded_at
FROM int.claims AS c
LEFT JOIN int.incidents AS i
    ON c.incident_key = i.incident_key
LEFT JOIN organisation_lookup AS o
    ON c.agency_key = o.agency_key
   AND c.business_unit_key = o.business_unit_key
   AND c.workplace_key = o.workplace_key
LEFT JOIN injury_management_summary AS im
    ON c.claim_key = im.claim_key
WHERE c.load_batch_id = @load_batch_id;


-- Quick row-count confirmation for the rebuilt mart.
SELECT
    'mart.claims_operational' AS table_name,
    COUNT(*) AS row_count
FROM mart.claims_operational;

-- Operational validation checks compare the mart to the source claim set and
-- surface missing joins or classification issues for reporting caveats.
SELECT
    'int.claims row count' AS check_name,
    COUNT(*) AS check_value
FROM int.claims
WHERE load_batch_id = @load_batch_id

UNION ALL

SELECT
    'mart.claims_operational row count',
    COUNT(*)
FROM mart.claims_operational
WHERE load_batch_id = @load_batch_id

UNION ALL

SELECT
    'missing claim_key rows',
    COUNT(*)
FROM mart.claims_operational
WHERE claim_key IS NULL

UNION ALL

SELECT
    'missing agency reporting name rows',
    COUNT(*)
FROM mart.claims_operational
WHERE agency_reporting_name IS NULL

UNION ALL

SELECT
    'missing incident date rows',
    COUNT(*)
FROM mart.claims_operational
WHERE incident_date IS NULL

UNION ALL

SELECT
    'claims with classification review required',
    COUNT(*)
FROM mart.claims_operational
WHERE claim_classification_review_required_flag = 1

UNION ALL

SELECT
    'incidents with classification review required',
    COUNT(*)
FROM mart.claims_operational
WHERE incident_classification_review_required_flag = 1

UNION ALL

SELECT
    'incidents missing workplace key',
    COUNT(*)
FROM mart.claims_operational
WHERE incident_missing_workplace_flag = 1

UNION ALL

SELECT
    'incidents with negative report lag',
    COUNT(*)
FROM mart.claims_operational
WHERE incident_negative_report_lag_flag = 1;


-- Summarise operational claims for Power BI and management reporting without
-- exposing raw worker or source identifiers.
IF OBJECT_ID('dbo.vw_claims_operational_summary', 'V') IS NOT NULL
    DROP VIEW dbo.vw_claims_operational_summary;
GO

CREATE VIEW dbo.vw_claims_operational_summary AS
SELECT
    reporting_period,
    agency_reporting_name,
    claim_type_reporting,
    claim_status_reporting,
    liability_status_reporting,
    injury_type_group,
    injury_type_reporting,

    COUNT(*) AS claim_count,
    SUM(CASE WHEN lost_time_flag = 1 THEN 1 ELSE 0 END) AS lost_time_claim_count,
    SUM(CASE WHEN serious_incident_flag = 1 THEN 1 ELSE 0 END) AS serious_incident_claim_count,
    SUM(days_lost_to_date) AS total_days_lost,
    AVG(CAST(days_lost_to_date AS DECIMAL(18, 2))) AS average_days_lost,

    SUM(CASE WHEN claim_classification_review_required_flag = 1 THEN 1 ELSE 0 END)
        AS claim_classification_review_count,
    SUM(CASE WHEN incident_classification_review_required_flag = 1 THEN 1 ELSE 0 END)
        AS incident_classification_review_count,
    SUM(CASE WHEN incident_missing_workplace_flag = 1 THEN 1 ELSE 0 END)
        AS incident_missing_workplace_count,
    SUM(CASE WHEN incident_negative_report_lag_flag = 1 THEN 1 ELSE 0 END)
        AS incident_negative_report_lag_count
FROM mart.claims_operational
GROUP BY
    reporting_period,
    agency_reporting_name,
    claim_type_reporting,
    claim_status_reporting,
    liability_status_reporting,
    injury_type_group,
    injury_type_reporting;
GO


-- Summarise return-to-work outcomes from the operational mart so dashboard and
-- reporting queries use the same denominator and achievement-rate logic.
IF OBJECT_ID('dbo.vw_return_to_work_summary', 'V') IS NOT NULL
    DROP VIEW dbo.vw_return_to_work_summary;
GO

CREATE VIEW dbo.vw_return_to_work_summary AS
SELECT
    reporting_period,
    agency_reporting_name,
    injury_type_group,
    injury_type_reporting,
    claim_type_reporting,

    COUNT(*) AS claim_count,

    SUM(CASE WHEN injury_management_case_count > 0 THEN 1 ELSE 0 END)
        AS claims_with_injury_management_count,

    SUM(CASE WHEN active_injury_management_case_count > 0 THEN 1 ELSE 0 END)
        AS claims_with_active_injury_management_count,

    SUM(CASE WHEN return_to_work_plan_required_flag = 1 THEN 1 ELSE 0 END)
        AS return_to_work_plan_required_count,

    SUM(CASE WHEN return_to_work_achieved_flag = 1 THEN 1 ELSE 0 END)
        AS return_to_work_achieved_count,

    CAST(
        SUM(CASE WHEN return_to_work_achieved_flag = 1 THEN 1 ELSE 0 END) * 1.0
        / NULLIF(SUM(CASE WHEN return_to_work_plan_required_flag = 1 THEN 1 ELSE 0 END), 0)
        AS DECIMAL(10, 4)
    ) AS return_to_work_rate,

    SUM(CASE WHEN lost_time_flag = 1 THEN 1 ELSE 0 END)
        AS lost_time_claim_count,

    SUM(days_lost_to_date) AS total_days_lost,

    AVG(CASE
            WHEN lost_time_flag = 1
            THEN CAST(days_lost_to_date AS DECIMAL(18, 2))
        END) AS average_days_lost_for_lost_time_claims
FROM mart.claims_operational
GROUP BY
    reporting_period,
    agency_reporting_name,
    injury_type_group,
    injury_type_reporting,
    claim_type_reporting;
GO



-- Validate the return-to-work summary and provide an agency-level review slice
-- for checking whether calculated rates look plausible.
SELECT
    'vw_return_to_work_summary' AS view_name,
    COUNT(*) AS row_count,
    SUM(claim_count) AS total_claim_count,
    SUM(claims_with_injury_management_count) AS claims_with_injury_management_count,
    SUM(claims_with_active_injury_management_count) AS claims_with_active_injury_management_count,
    SUM(return_to_work_plan_required_count) AS return_to_work_plan_required_count,
    SUM(return_to_work_achieved_count) AS return_to_work_achieved_count,
    CAST(
        SUM(return_to_work_achieved_count) * 1.0
        / NULLIF(SUM(return_to_work_plan_required_count), 0)
        AS DECIMAL(10, 4)
    ) AS overall_return_to_work_rate,
    SUM(lost_time_claim_count) AS lost_time_claim_count,
    SUM(total_days_lost) AS total_days_lost
FROM dbo.vw_return_to_work_summary;

SELECT
    agency_reporting_name,
    SUM(return_to_work_plan_required_count) AS return_to_work_plan_required_count,
    SUM(return_to_work_achieved_count) AS return_to_work_achieved_count,
    CAST(
        SUM(return_to_work_achieved_count) * 1.0
        / NULLIF(SUM(return_to_work_plan_required_count), 0)
        AS DECIMAL(10, 4)
    ) AS return_to_work_rate,
    SUM(total_days_lost) AS total_days_lost
FROM dbo.vw_return_to_work_summary
GROUP BY
    agency_reporting_name
ORDER BY
    return_to_work_rate DESC;



-- Final validation ties the base mart and reporting views together for build
-- notes, QA evidence, and interview demo checks.
SELECT
    'mart.claims_operational' AS object_name,
    COUNT(*) AS row_count,
    COUNT(DISTINCT claim_key) AS distinct_claim_count,
    SUM(CASE WHEN agency_reporting_name IS NULL THEN 1 ELSE 0 END) AS missing_agency_name_count,
    SUM(CASE WHEN claim_key IS NULL THEN 1 ELSE 0 END) AS missing_claim_key_count,
    SUM(CASE WHEN claim_classification_review_required_flag = 1 THEN 1 ELSE 0 END) AS claim_review_count,
    SUM(CASE WHEN incident_classification_review_required_flag = 1 THEN 1 ELSE 0 END) AS incident_review_count
FROM mart.claims_operational

UNION ALL

SELECT
    'dbo.vw_claims_operational_summary',
    SUM(claim_count),
    SUM(claim_count),
    0,
    0,
    SUM(claim_classification_review_count),
    SUM(incident_classification_review_count)
FROM dbo.vw_claims_operational_summary

UNION ALL

SELECT
    'dbo.vw_return_to_work_summary',
    SUM(claim_count),
    SUM(claim_count),
    0,
    0,
    0,
    0
FROM dbo.vw_return_to_work_summary;
