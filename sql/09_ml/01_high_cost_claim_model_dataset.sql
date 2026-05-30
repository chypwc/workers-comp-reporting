USE WorkersCompReporting;
GO

/*
    Purpose:
    - create a claim-level, privacy-aware modelling view for Python;
    - use curated mart and integration outputs rather than raw source extracts;
    - keep one row per claim for supervised learning;
    - provide a labelled target for high-cost-claim classification;
    - avoid direct worker, claim-number, payment, incident, raw-record, and
      source-system identifier columns.

    Source consistency checked before writing:
    - int.claims provides conformed claim dates, classifications, lost-time
      flags, days lost, generated keys, review flags, and load metadata;
    - int.incidents provides serious-incident flags and report-lag measures;
    - int.injury_management_cases provides return-to-work case indicators;
    - int.claim_payments contains payment and cost fields, but those are not
      exposed here as model features to avoid target leakage;
    - mart.claims_financial already calculates high_cost_claim_flag from the
      P90 claim-cost threshold;
    - mart.claims_operational carries operational descriptors at the same
      one-row-per-claim grain.

    Leakage control:
    - target_high_cost_claim_flag is the supervised label;
    - payment, recovery, GST, net payment, claim cost, and high-cost threshold
      amounts are intentionally excluded from the model feature set;
    - the Python model deliberately uses a production-conservative feature set
      because some lifecycle fields in this view may not be available at the
      intended early scoring point in a real production process;
    - claim status, liability status, claim age, days lost, return-to-work, and
      injury-management fields are retained for profiling and future experiments
      only, not the first-pass training feature set;
    - model scripts should exclude validation and caveat columns from training.
*/

IF OBJECT_ID('dbo.vw_high_cost_claim_model_dataset', 'V') IS NOT NULL
    DROP VIEW dbo.vw_high_cost_claim_model_dataset;
GO

CREATE VIEW dbo.vw_high_cost_claim_model_dataset AS
WITH claim_model_base AS (
    SELECT
        f.reporting_period,
        f.claim_key,

        f.agency_reporting_name,
        f.business_unit_reporting_name,
        f.workplace_region,
        f.workplace_type,

        f.claim_type_reporting,
        f.claim_type_group,
        f.claim_status_reporting,
        f.claim_status_group,
        f.liability_status_reporting,
        f.liability_status_group,

        f.injury_type_reporting,
        f.injury_type_group,
        f.psychological_physical_flag_reporting,
        f.psychological_physical_group,

        f.lost_time_flag,
        f.days_lost_to_date,
        o.claim_age_days,
        o.report_lag_days,
        o.serious_incident_flag,

        o.injury_management_case_count,
        o.active_injury_management_case_count,
        o.return_to_work_plan_required_flag,
        o.return_to_work_achieved_flag,

        f.claim_classification_review_required_flag,
        o.incident_classification_review_required_flag,
        o.incident_missing_workplace_flag,
        o.incident_negative_report_lag_flag,
        f.payment_review_required_flag,

        f.high_cost_claim_flag
    FROM mart.claims_financial AS f
    LEFT JOIN mart.claims_operational AS o
        ON f.claim_key = o.claim_key
       AND f.reporting_period = o.reporting_period
)
SELECT
    ROW_NUMBER() OVER (
        ORDER BY
            reporting_period,
            agency_reporting_name,
            business_unit_reporting_name,
            claim_type_reporting,
            injury_type_reporting,
            claim_status_reporting,
            claim_key
    ) AS model_row_number,

    reporting_period,

    -- Supervised-learning label. This is the only high-cost output column that
    -- the Python model should predict.
    CAST(high_cost_claim_flag AS INT) AS target_high_cost_claim_flag,

    -- Categorical descriptors. Python uses a conservative subset of these as
    -- model features and excludes later lifecycle status fields.
    ISNULL(agency_reporting_name, 'Unknown') AS agency_reporting_name,
    ISNULL(business_unit_reporting_name, 'Unknown') AS business_unit_reporting_name,
    ISNULL(workplace_region, 'Unknown') AS workplace_region,
    ISNULL(workplace_type, 'Unknown') AS workplace_type,

    ISNULL(claim_type_reporting, 'Unknown') AS claim_type_reporting,
    ISNULL(claim_type_group, 'Unknown') AS claim_type_group,
    ISNULL(claim_status_reporting, 'Unknown') AS claim_status_reporting,
    ISNULL(claim_status_group, 'Unknown') AS claim_status_group,
    ISNULL(liability_status_reporting, 'Unknown') AS liability_status_reporting,
    ISNULL(liability_status_group, 'Unknown') AS liability_status_group,

    ISNULL(injury_type_reporting, 'Unknown') AS injury_type_reporting,
    ISNULL(injury_type_group, 'Unknown') AS injury_type_group,
    ISNULL(psychological_physical_flag_reporting, 'Unknown') AS psychological_physical_flag_reporting,
    ISNULL(psychological_physical_group, 'Unknown') AS psychological_physical_group,

    -- Operational and lifecycle fields. Python uses only the early-available
    -- serious_incident_flag, lost_time_flag, and report_lag_band fields for the
    -- first-pass conservative model. The remaining lifecycle fields are exposed
    -- for profiling, governance review, and optional future experiments only.
    CAST(ISNULL(lost_time_flag, 0) AS INT) AS lost_time_flag,
    CAST(ISNULL(serious_incident_flag, 0) AS INT) AS serious_incident_flag,
    ISNULL(days_lost_to_date, 0) AS days_lost_to_date,
    ISNULL(claim_age_days, 0) AS claim_age_days,
    ISNULL(report_lag_days, 0) AS report_lag_days,
    ISNULL(injury_management_case_count, 0) AS injury_management_case_count,
    ISNULL(active_injury_management_case_count, 0) AS active_injury_management_case_count,
    CAST(ISNULL(return_to_work_plan_required_flag, 0) AS INT) AS return_to_work_plan_required_flag,
    CAST(ISNULL(return_to_work_achieved_flag, 0) AS INT) AS return_to_work_achieved_flag,

    CASE
        WHEN ISNULL(days_lost_to_date, 0) = 0 THEN '00 no days lost'
        WHEN days_lost_to_date BETWEEN 1 AND 14 THEN '01 1-14 days'
        WHEN days_lost_to_date BETWEEN 15 AND 60 THEN '02 15-60 days'
        WHEN days_lost_to_date BETWEEN 61 AND 180 THEN '03 61-180 days'
        ELSE '04 181+ days'
    END AS days_lost_band,

    CASE
        WHEN claim_age_days IS NULL THEN 'Unknown'
        WHEN claim_age_days < 30 THEN '01 under 30 days'
        WHEN claim_age_days BETWEEN 30 AND 89 THEN '02 30-89 days'
        WHEN claim_age_days BETWEEN 90 AND 179 THEN '03 90-179 days'
        WHEN claim_age_days BETWEEN 180 AND 364 THEN '04 180-364 days'
        ELSE '05 365+ days'
    END AS claim_age_band,

    CASE
        WHEN report_lag_days IS NULL THEN 'Unknown'
        WHEN report_lag_days < 0 THEN 'Review: negative report lag'
        WHEN report_lag_days = 0 THEN '00 same day'
        WHEN report_lag_days BETWEEN 1 AND 7 THEN '01 1-7 days'
        WHEN report_lag_days BETWEEN 8 AND 30 THEN '02 8-30 days'
        ELSE '03 31+ days'
    END AS report_lag_band,

    -- Review and caveat fields. Keep these for profiling and fairness checks;
    -- exclude them from first-pass model training unless deliberately testing
    -- control-signal usefulness.
    CAST(ISNULL(claim_classification_review_required_flag, 0) AS INT)
        AS claim_classification_review_required_flag,
    CAST(ISNULL(incident_classification_review_required_flag, 0) AS INT)
        AS incident_classification_review_required_flag,
    CAST(ISNULL(incident_missing_workplace_flag, 0) AS INT)
        AS incident_missing_workplace_flag,
    CAST(ISNULL(incident_negative_report_lag_flag, 0) AS INT)
        AS incident_negative_report_lag_flag,
    CAST(ISNULL(payment_review_required_flag, 0) AS INT)
        AS payment_review_required_flag,

    CASE
        WHEN claim_classification_review_required_flag = 1
          OR ISNULL(incident_classification_review_required_flag, 0) = 1
          OR ISNULL(incident_missing_workplace_flag, 0) = 1
          OR ISNULL(incident_negative_report_lag_flag, 0) = 1
          OR payment_review_required_flag = 1
        THEN 1
        ELSE 0
    END AS model_record_review_required_flag,

    'Synthetic portfolio ML dataset. Excludes direct identifiers and cost/payment amount features.'
        AS model_caveat
FROM claim_model_base;
GO


/*
    Validation block for SSMS.

    Expected 2025-06 headline based on current curated mart:
    - 2,000 model rows;
    - 200 high-cost target rows;
    - no exposed direct worker/source identifiers.
*/

SELECT
    'dbo.vw_high_cost_claim_model_dataset' AS validation_area,
    COUNT(*) AS model_row_count,
    SUM(target_high_cost_claim_flag) AS high_cost_target_count,
    CAST(
        SUM(target_high_cost_claim_flag) * 1.0 / NULLIF(COUNT(*), 0)
        AS DECIMAL(10, 4)
    ) AS high_cost_target_rate,
    SUM(model_record_review_required_flag) AS model_record_review_required_count
FROM dbo.vw_high_cost_claim_model_dataset
WHERE reporting_period = '2025-06';
GO

SELECT
    reporting_period,
    agency_reporting_name,
    injury_type_group,
    claim_type_group,
    COUNT(*) AS model_row_count,
    SUM(target_high_cost_claim_flag) AS high_cost_target_count,
    CAST(
        SUM(target_high_cost_claim_flag) * 1.0 / NULLIF(COUNT(*), 0)
        AS DECIMAL(10, 4)
    ) AS high_cost_target_rate
FROM dbo.vw_high_cost_claim_model_dataset
WHERE reporting_period = '2025-06'
GROUP BY
    reporting_period,
    agency_reporting_name,
    injury_type_group,
    claim_type_group
HAVING COUNT(*) >= 10
ORDER BY
    high_cost_target_count DESC,
    high_cost_target_rate DESC,
    model_row_count DESC;
GO

SELECT TOP 20
    model_row_number,
    reporting_period,
    target_high_cost_claim_flag,
    agency_reporting_name,
    claim_type_group,
    injury_type_group,
    psychological_physical_group,
    lost_time_flag,
    serious_incident_flag,
    days_lost_band,
    claim_age_band,
    report_lag_band,
    model_record_review_required_flag
FROM dbo.vw_high_cost_claim_model_dataset
WHERE reporting_period = '2025-06'
ORDER BY
    target_high_cost_claim_flag DESC,
    model_row_number;
GO
