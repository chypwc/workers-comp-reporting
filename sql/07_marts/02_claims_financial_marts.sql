USE WorkersCompReporting;
GO

/*
    Claims financial mart and views.

    Purpose:
    - create claim-level financial reporting outputs;
    - support Excel claims expense notes;
    - support Power BI financial and claims costs page;
    - apply duplicate payment treatment for financial measures;
    - preserve review flags and caveats for data quality visibility.

    Main sources:
    - int.claims;
    - int.claim_payments;
    - int.claim_liability_valuation;
    - stg.agencies_workplaces_reference as the current organisation lookup.

    Important reporting rule:
    - Financial claim cost totals use payment_reconciliation_include_flag = 1.
    - Duplicate extra payment rows are excluded from cost totals but remain visible through review counts.
*/

IF NOT EXISTS (
    SELECT 1
    FROM sys.schemas
    WHERE name = 'mart'
)
BEGIN
    -- The mart schema holds curated, privacy-aware reporting tables used by
    -- Excel packs, Power BI, controlled extracts, and demo queries.
    EXEC('CREATE SCHEMA mart');
END;
GO


-- Rebuild the claim-level financial mart for the selected reporting period.
-- This makes payment, recovery, GST, cost, and review-flag logic repeatable.
IF OBJECT_ID('mart.claims_financial', 'U') IS NOT NULL
    DROP TABLE mart.claims_financial;
GO

CREATE TABLE mart.claims_financial (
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

    lost_time_flag BIT NULL,
    days_lost_to_date INT NULL,

    payment_row_count INT NOT NULL,
    included_payment_row_count INT NOT NULL,
    duplicate_extra_payment_row_count INT NOT NULL,
    payment_category_review_required_count INT NOT NULL,

    gross_payment_amount DECIMAL(18, 2) NOT NULL,
    recovery_amount DECIMAL(18, 2) NOT NULL,
    gst_amount DECIMAL(18, 2) NOT NULL,
    net_payment_amount DECIMAL(18, 2) NOT NULL,
    claim_cost_amount DECIMAL(18, 2) NOT NULL,

    high_cost_threshold_p90 DECIMAL(18, 2) NULL,
    high_cost_claim_flag BIT NOT NULL,

    claim_classification_review_required_flag BIT NOT NULL,
    payment_review_required_flag BIT NOT NULL,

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

-- Select the latest controlled load batch for this period so financial totals
-- reconcile back to the audited ingestion process.
SELECT @load_batch_id = MAX(load_batch_id)
FROM dq.load_batch
WHERE reporting_period = @reporting_period;

-- Build the mart in clear stages: organisation_lookup adds reporting hierarchy;
-- payment_all_summary keeps all payment rows for review counts;
-- payment_included_summary keeps only reconciliation-approved rows for dollars;
-- claim_base combines claim descriptors and payment measures; and
-- claim_with_threshold adds the P90 high-cost benchmark used for analysis.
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
payment_all_summary AS (
    SELECT
        claim_key,
        COUNT(*) AS payment_row_count,
        SUM(CASE WHEN payment_reconciliation_include_flag = 1 THEN 1 ELSE 0 END)
            AS included_payment_row_count,
        SUM(CASE WHEN payment_reconciliation_include_flag = 0 THEN 1 ELSE 0 END)
            AS duplicate_extra_payment_row_count,
        SUM(CASE WHEN payment_category_review_required_flag = 1 THEN 1 ELSE 0 END)
            AS payment_category_review_required_count,
        SUM(CASE WHEN classification_review_required_flag = 1 THEN 1 ELSE 0 END)
            AS payment_classification_review_required_count
    FROM int.claim_payments
    WHERE load_batch_id = @load_batch_id
    GROUP BY claim_key
),
payment_included_summary AS (
    SELECT
        claim_key,
        SUM(payment_amount) AS gross_payment_amount,
        SUM(recovery_amount) AS recovery_amount,
        SUM(gst_amount) AS gst_amount,
        SUM(net_payment_amount) AS net_payment_amount,
        SUM(claim_cost_amount) AS claim_cost_amount
    FROM int.claim_payments
    WHERE load_batch_id = @load_batch_id
      AND payment_reconciliation_include_flag = 1
    GROUP BY claim_key
),
claim_base AS (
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

        c.lost_time_flag,
        c.days_lost_to_date,

        ISNULL(pa.payment_row_count, 0) AS payment_row_count,
        ISNULL(pa.included_payment_row_count, 0) AS included_payment_row_count,
        ISNULL(pa.duplicate_extra_payment_row_count, 0) AS duplicate_extra_payment_row_count,
        ISNULL(pa.payment_category_review_required_count, 0) AS payment_category_review_required_count,
        ISNULL(pa.payment_classification_review_required_count, 0) AS payment_classification_review_required_count,

        ISNULL(pi.gross_payment_amount, 0) AS gross_payment_amount,
        ISNULL(pi.recovery_amount, 0) AS recovery_amount,
        ISNULL(pi.gst_amount, 0) AS gst_amount,
        ISNULL(pi.net_payment_amount, 0) AS net_payment_amount,
        ISNULL(pi.claim_cost_amount, 0) AS claim_cost_amount,

        c.classification_review_required_flag AS claim_classification_review_required_flag,

        c.source_system,
        c.extract_date,
        c.reporting_period,
        c.source_file_name,
        c.load_batch_id,
        c.loaded_at
    FROM int.claims AS c
    LEFT JOIN organisation_lookup AS o
        ON c.workplace_key = o.workplace_key
    LEFT JOIN payment_all_summary AS pa
        ON c.claim_key = pa.claim_key
    LEFT JOIN payment_included_summary AS pi
        ON c.claim_key = pi.claim_key
    WHERE c.load_batch_id = @load_batch_id
),
claim_with_threshold AS (
    SELECT
        *,
        PERCENTILE_CONT(0.90) WITHIN GROUP (
            ORDER BY claim_cost_amount
        ) OVER () AS high_cost_threshold_p90
    FROM claim_base
)
INSERT INTO mart.claims_financial (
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
    lost_time_flag,
    days_lost_to_date,
    payment_row_count,
    included_payment_row_count,
    duplicate_extra_payment_row_count,
    payment_category_review_required_count,
    gross_payment_amount,
    recovery_amount,
    gst_amount,
    net_payment_amount,
    claim_cost_amount,
    high_cost_threshold_p90,
    high_cost_claim_flag,
    claim_classification_review_required_flag,
    payment_review_required_flag,
    source_system,
    extract_date,
    reporting_period,
    source_file_name,
    load_batch_id,
    loaded_at
)
SELECT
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
    lost_time_flag,
    days_lost_to_date,
    payment_row_count,
    included_payment_row_count,
    duplicate_extra_payment_row_count,
    payment_category_review_required_count,
    gross_payment_amount,
    recovery_amount,
    gst_amount,
    net_payment_amount,
    claim_cost_amount,
    CAST(high_cost_threshold_p90 AS DECIMAL(18, 2)) AS high_cost_threshold_p90,
    CASE
        WHEN claim_cost_amount >= high_cost_threshold_p90 THEN 1
        ELSE 0
    END AS high_cost_claim_flag,
    claim_classification_review_required_flag,
    CASE
        WHEN duplicate_extra_payment_row_count > 0
          OR payment_category_review_required_count > 0
          OR payment_classification_review_required_count > 0
        THEN 1
        ELSE 0
    END AS payment_review_required_flag,
    source_system,
    extract_date,
    reporting_period,
    source_file_name,
    load_batch_id,
    loaded_at
FROM claim_with_threshold;
GO


DECLARE @reporting_period NVARCHAR(20) = '2025-06';
DECLARE @load_batch_id INT;

-- Re-declare the reporting-period variables after GO because each SQL Server
-- batch has its own variable scope.
SELECT @load_batch_id = MAX(load_batch_id)
FROM dq.load_batch
WHERE reporting_period = @reporting_period;

-- Validate core financial mart totals and high-cost claim flags before the
-- downstream views are used by Excel or Power BI.
SELECT
    'mart.claims_financial' AS table_name,
    COUNT(*) AS row_count,
    COUNT(DISTINCT claim_key) AS distinct_claim_count,
    SUM(payment_row_count) AS payment_row_count,
    SUM(included_payment_row_count) AS included_payment_row_count,
    SUM(duplicate_extra_payment_row_count) AS duplicate_extra_payment_row_count,
    SUM(gross_payment_amount) AS gross_payment_amount,
    SUM(recovery_amount) AS recovery_amount,
    SUM(gst_amount) AS gst_amount,
    SUM(net_payment_amount) AS net_payment_amount,
    SUM(claim_cost_amount) AS claim_cost_amount,
    SUM(CASE WHEN high_cost_claim_flag = 1 THEN 1 ELSE 0 END) AS high_cost_claim_count
FROM mart.claims_financial
WHERE load_batch_id = @load_batch_id;

SELECT
    'int.claims row count' AS check_name,
    COUNT(*) AS check_value
FROM int.claims
WHERE load_batch_id = @load_batch_id

UNION ALL

SELECT
    'mart.claims_financial row count',
    COUNT(*)
FROM mart.claims_financial
WHERE load_batch_id = @load_batch_id

UNION ALL

SELECT
    'missing claim_key rows',
    COUNT(*)
FROM mart.claims_financial
WHERE claim_key IS NULL

UNION ALL

SELECT
    'missing agency reporting name rows',
    COUNT(*)
FROM mart.claims_financial
WHERE agency_reporting_name IS NULL

UNION ALL

SELECT
    'claims with duplicate extra payment rows',
    COUNT(*)
FROM mart.claims_financial
WHERE duplicate_extra_payment_row_count > 0

UNION ALL

SELECT
    'claims with payment review required',
    COUNT(*)
FROM mart.claims_financial
WHERE payment_review_required_flag = 1

UNION ALL

SELECT
    'claims with classification review required',
    COUNT(*)
FROM mart.claims_financial
WHERE claim_classification_review_required_flag = 1

UNION ALL

SELECT
    'high cost claims',
    COUNT(*)
FROM mart.claims_financial
WHERE high_cost_claim_flag = 1;

-- Review the high-cost claim distribution by injury type. This supports the
-- cost-driver narrative without placing analysis outputs in raw source tables.
SELECT
    injury_type_group,
    injury_type_reporting,
    COUNT(*) AS claim_count,
    SUM(CASE WHEN high_cost_claim_flag = 1 THEN 1 ELSE 0 END) AS high_cost_claim_count,
    CAST(
        SUM(CASE WHEN high_cost_claim_flag = 1 THEN 1 ELSE 0 END) * 1.0
        / NULLIF(COUNT(*), 0)
        AS DECIMAL(10, 4)
    ) AS high_cost_claim_rate,
    SUM(claim_cost_amount) AS claim_cost_amount,
    AVG(claim_cost_amount) AS average_claim_cost_amount
FROM mart.claims_financial
WHERE load_batch_id = @load_batch_id
GROUP BY
    injury_type_group,
    injury_type_reporting
ORDER BY
    claim_cost_amount DESC;



-- Aggregate claim financial measures for dashboard slicing. This is the main
-- Power BI source for claim cost, review, duplicate exclusion, and high-cost
-- monitoring.
IF OBJECT_ID('dbo.vw_claims_financial_summary', 'V') IS NOT NULL
    DROP VIEW dbo.vw_claims_financial_summary;
GO

CREATE VIEW dbo.vw_claims_financial_summary AS
SELECT
    reporting_period,
    agency_reporting_name,
    business_unit_reporting_name,
    workplace_region,
    claim_type_reporting,
    claim_type_group,
    injury_type_reporting,
    injury_type_group,
    psychological_physical_flag_reporting,
    psychological_physical_group,
    claim_status_reporting,
    claim_status_group,

    COUNT(*) AS claim_count,
    SUM(CASE WHEN lost_time_flag = 1 THEN 1 ELSE 0 END) AS lost_time_claim_count,
    SUM(CASE WHEN high_cost_claim_flag = 1 THEN 1 ELSE 0 END) AS high_cost_claim_count,

    SUM(days_lost_to_date) AS total_days_lost,

    SUM(gross_payment_amount) AS gross_payment_amount,
    SUM(recovery_amount) AS recovery_amount,
    SUM(gst_amount) AS gst_amount,
    SUM(net_payment_amount) AS net_payment_amount,
    SUM(claim_cost_amount) AS claim_cost_amount,

    AVG(claim_cost_amount) AS average_claim_cost_amount,
    MAX(high_cost_threshold_p90) AS high_cost_threshold_p90,

    SUM(duplicate_extra_payment_row_count) AS duplicate_extra_payment_row_count,
    SUM(payment_category_review_required_count) AS payment_category_review_required_count,
    SUM(CASE WHEN payment_review_required_flag = 1 THEN 1 ELSE 0 END) AS payment_review_claim_count,
    SUM(CASE WHEN claim_classification_review_required_flag = 1 THEN 1 ELSE 0 END) AS claim_classification_review_count
FROM mart.claims_financial
GROUP BY
    reporting_period,
    agency_reporting_name,
    business_unit_reporting_name,
    workplace_region,
    claim_type_reporting,
    claim_type_group,
    injury_type_reporting,
    injury_type_group,
    psychological_physical_flag_reporting,
    psychological_physical_group,
    claim_status_reporting,
    claim_status_group;
GO

SELECT
    'dbo.vw_claims_financial_summary' AS view_name,
    COUNT(*) AS row_count,
    SUM(claim_count) AS total_claim_count,
    SUM(lost_time_claim_count) AS total_lost_time_claim_count,
    SUM(high_cost_claim_count) AS total_high_cost_claim_count,
    SUM(claim_cost_amount) AS total_claim_cost_amount,
    SUM(duplicate_extra_payment_row_count) AS duplicate_extra_payment_row_count
FROM dbo.vw_claims_financial_summary
WHERE reporting_period = '2025-06';

SELECT TOP 10
    agency_reporting_name,
    claim_count,
    high_cost_claim_count,
    claim_cost_amount,
    average_claim_cost_amount,
    duplicate_extra_payment_row_count,
    payment_review_claim_count
FROM dbo.vw_claims_financial_summary
WHERE reporting_period = '2025-06'
ORDER BY claim_cost_amount DESC;



-- Build an annual-report-style claims expense note from included payment rows.
-- Duplicate exclusions are retained as caveats so the note can reconcile while
-- still showing data-quality treatment transparently.
IF OBJECT_ID('dbo.vw_claims_expense_note', 'V') IS NOT NULL
    DROP VIEW dbo.vw_claims_expense_note;
GO

CREATE OR ALTER VIEW dbo.vw_claims_expense_note AS
WITH payment_note_lines AS (
    SELECT
        p.reporting_period,
        p.payment_category_reporting,
        p.payment_category_group,
        p.claims_expense_note_line,

        COUNT(*) AS payment_row_count,
        COUNT(DISTINCT p.claim_key) AS claim_count,

        SUM(p.payment_amount) AS gross_payment_amount,
        SUM(p.recovery_amount) AS recovery_amount,
        SUM(p.gst_amount) AS gst_amount,
        SUM(p.net_payment_amount) AS net_payment_amount,
        SUM(p.claim_cost_amount) AS claim_cost_amount,

        SUM(CASE WHEN p.payment_category_review_required_flag = 1 THEN 1 ELSE 0 END)
            AS payment_category_review_required_count,
        SUM(CASE WHEN p.classification_review_required_flag = 1 THEN 1 ELSE 0 END)
            AS classification_review_required_count
    FROM int.claim_payments AS p
    WHERE p.payment_reconciliation_include_flag = 1
    GROUP BY
        p.reporting_period,
        p.payment_category_reporting,
        p.payment_category_group,
        p.claims_expense_note_line
),
duplicate_exclusions AS (
    SELECT
        reporting_period,
        payment_category_reporting,
        payment_category_group,
        claims_expense_note_line,

        COUNT(*) AS excluded_duplicate_payment_row_count,
        SUM(payment_amount) AS excluded_duplicate_gross_payment_amount,
        SUM(recovery_amount) AS excluded_duplicate_recovery_amount,
        SUM(gst_amount) AS excluded_duplicate_gst_amount,
        SUM(net_payment_amount) AS excluded_duplicate_net_payment_amount
    FROM int.claim_payments
    WHERE payment_reconciliation_include_flag = 0
    GROUP BY
        reporting_period,
        payment_category_reporting,
        payment_category_group,
        claims_expense_note_line
)
SELECT
    n.reporting_period,
    n.payment_category_group,
    n.payment_category_reporting,
    n.claims_expense_note_line,

    n.payment_row_count,
    n.claim_count,

    n.gross_payment_amount,
    n.recovery_amount,
    n.gst_amount,
    n.net_payment_amount,
    n.claim_cost_amount,

    ISNULL(d.excluded_duplicate_payment_row_count, 0)
        AS excluded_duplicate_payment_row_count,
    ISNULL(d.excluded_duplicate_gross_payment_amount, 0)
        AS excluded_duplicate_gross_payment_amount,
    ISNULL(d.excluded_duplicate_recovery_amount, 0)
        AS excluded_duplicate_recovery_amount,
    ISNULL(d.excluded_duplicate_gst_amount, 0)
        AS excluded_duplicate_gst_amount,
    ISNULL(d.excluded_duplicate_net_payment_amount, 0)
        AS excluded_duplicate_net_payment_amount,

    n.payment_category_review_required_count,
    n.classification_review_required_count,

    CASE
        WHEN n.payment_category_review_required_count > 0
          OR n.classification_review_required_count > 0
          OR ISNULL(d.excluded_duplicate_payment_row_count, 0) > 0
        THEN 1
        ELSE 0
    END AS note_line_review_required_flag
FROM payment_note_lines AS n
LEFT JOIN duplicate_exclusions AS d
    ON n.reporting_period = d.reporting_period
   AND n.payment_category_reporting = d.payment_category_reporting
   AND n.payment_category_group = d.payment_category_group
   AND n.claims_expense_note_line = d.claims_expense_note_line;
GO


SELECT
    'dbo.vw_claims_expense_note' AS view_name,
    COUNT(*) AS row_count,
    SUM(payment_row_count) AS payment_row_count,
    SUM(claim_cost_amount) AS claim_cost_amount,
    SUM(excluded_duplicate_payment_row_count) AS excluded_duplicate_payment_row_count,
    SUM(excluded_duplicate_gross_payment_amount) AS excluded_duplicate_gross_payment_amount
FROM dbo.vw_claims_expense_note
WHERE reporting_period = '2025-06';

SELECT
    payment_category_group,
    payment_category_reporting,
    claims_expense_note_line,
    payment_row_count,
    claim_count,
    gross_payment_amount,
    recovery_amount,
    gst_amount,
    net_payment_amount,
    claim_cost_amount,
    excluded_duplicate_payment_row_count,
    note_line_review_required_flag
FROM dbo.vw_claims_expense_note
WHERE reporting_period = '2025-06'
ORDER BY
    payment_category_group,
    payment_category_reporting;



-- Combine claim cost measures with valuation totals into a compact insight
-- view for management commentary. It does not perform actuarial valuation; it
-- presents curated inputs that support trend and liability explanation.
CREATE OR ALTER VIEW dbo.vw_claims_trend_liability_insight AS
WITH claim_totals AS (
    SELECT
        reporting_period,
        COUNT(*) AS claim_count,
        SUM(CASE WHEN lost_time_flag = 1 THEN 1 ELSE 0 END) AS lost_time_claim_count,
        SUM(days_lost_to_date) AS total_days_lost,
        SUM(claim_cost_amount) AS total_claim_cost_amount,
        AVG(claim_cost_amount) AS average_claim_cost_amount,
        MAX(high_cost_threshold_p90) AS high_cost_threshold_p90,
        SUM(CASE WHEN high_cost_claim_flag = 1 THEN 1 ELSE 0 END) AS high_cost_claim_count
    FROM mart.claims_financial
    GROUP BY
        reporting_period
),
psychological_totals AS (
    SELECT
        reporting_period,
        COUNT(*) AS claim_count,
        SUM(CASE WHEN lost_time_flag = 1 THEN 1 ELSE 0 END) AS lost_time_claim_count,
        SUM(days_lost_to_date) AS total_days_lost,
        SUM(claim_cost_amount) AS total_claim_cost_amount,
        AVG(claim_cost_amount) AS average_claim_cost_amount,
        MAX(high_cost_threshold_p90) AS high_cost_threshold_p90,
        SUM(CASE WHEN high_cost_claim_flag = 1 THEN 1 ELSE 0 END) AS high_cost_claim_count
    FROM mart.claims_financial
    WHERE injury_type_group = 'Psychological Injury'
    GROUP BY
        reporting_period
),
high_cost_totals AS (
    SELECT
        reporting_period,
        COUNT(*) AS claim_count,
        SUM(CASE WHEN lost_time_flag = 1 THEN 1 ELSE 0 END) AS lost_time_claim_count,
        SUM(days_lost_to_date) AS total_days_lost,
        SUM(claim_cost_amount) AS total_claim_cost_amount,
        AVG(claim_cost_amount) AS average_claim_cost_amount,
        MAX(high_cost_threshold_p90) AS high_cost_threshold_p90,
        COUNT(*) AS high_cost_claim_count
    FROM mart.claims_financial
    WHERE high_cost_claim_flag = 1
    GROUP BY
        reporting_period
),
valuation_totals AS (
    SELECT
        reporting_period,
        SUM(closing_net_outstanding_liability) AS closing_net_outstanding_liability,
        SUM(movement_net_outstanding_liability) AS movement_net_outstanding_liability
    FROM int.claim_liability_valuation
    GROUP BY
        reporting_period
)
SELECT
    c.reporting_period,
    'All claims' AS insight_area,
    c.claim_count,
    c.lost_time_claim_count,
    c.total_days_lost,
    c.total_claim_cost_amount,
    c.average_claim_cost_amount,
    c.high_cost_threshold_p90,
    c.high_cost_claim_count,
    v.closing_net_outstanding_liability,
    v.movement_net_outstanding_liability
FROM claim_totals AS c
LEFT JOIN valuation_totals AS v
    ON c.reporting_period = v.reporting_period

UNION ALL

SELECT
    p.reporting_period,
    'Psychological injury' AS insight_area,
    p.claim_count,
    p.lost_time_claim_count,
    p.total_days_lost,
    p.total_claim_cost_amount,
    p.average_claim_cost_amount,
    p.high_cost_threshold_p90,
    p.high_cost_claim_count,
    NULL AS closing_net_outstanding_liability,
    NULL AS movement_net_outstanding_liability
FROM psychological_totals AS p

UNION ALL

SELECT
    h.reporting_period,
    'High-cost claims at P90 threshold' AS insight_area,
    h.claim_count,
    h.lost_time_claim_count,
    h.total_days_lost,
    h.total_claim_cost_amount,
    h.average_claim_cost_amount,
    h.high_cost_threshold_p90,
    h.high_cost_claim_count,
    NULL AS closing_net_outstanding_liability,
    NULL AS movement_net_outstanding_liability
FROM high_cost_totals AS h;
GO

SELECT
    *
FROM dbo.vw_claims_trend_liability_insight
WHERE reporting_period = '2025-06'
ORDER BY
    CASE insight_area
        WHEN 'All claims' THEN 1
        WHEN 'Psychological injury' THEN 2
        WHEN 'High-cost claims at P90 threshold' THEN 3
        ELSE 9
    END;



-- Final validation ties the base mart and reporting views together so the
-- claim-cost total can be checked across the curated layer.
SELECT
    'mart.claims_financial' AS object_name,
    COUNT(*) AS row_count,
    SUM(claim_cost_amount) AS claim_cost_amount,
    SUM(duplicate_extra_payment_row_count) AS duplicate_extra_payment_row_count,
    SUM(CASE WHEN high_cost_claim_flag = 1 THEN 1 ELSE 0 END) AS high_cost_claim_count
FROM mart.claims_financial
WHERE reporting_period = '2025-06'

UNION ALL

SELECT
    'dbo.vw_claims_financial_summary',
    SUM(claim_count),
    SUM(claim_cost_amount),
    SUM(duplicate_extra_payment_row_count),
    SUM(high_cost_claim_count)
FROM dbo.vw_claims_financial_summary
WHERE reporting_period = '2025-06'

UNION ALL

SELECT
    'dbo.vw_claims_expense_note',
    COUNT(DISTINCT claims_expense_note_line),
    SUM(claim_cost_amount),
    SUM(excluded_duplicate_payment_row_count),
    NULL
FROM dbo.vw_claims_expense_note
WHERE reporting_period = '2025-06'

UNION ALL

SELECT
    'dbo.vw_claims_trend_liability_insight',
    COUNT(*),
    SUM(CASE WHEN insight_area = 'All claims' THEN total_claim_cost_amount ELSE 0 END),
    NULL,
    SUM(CASE WHEN insight_area = 'All claims' THEN high_cost_claim_count ELSE 0 END)
FROM dbo.vw_claims_trend_liability_insight
WHERE reporting_period = '2025-06';
