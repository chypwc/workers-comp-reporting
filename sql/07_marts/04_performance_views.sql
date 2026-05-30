USE WorkersCompReporting;
GO

/*
    Performance views.

    Purpose:
    - create statement-of-performance style outputs for Excel and Power BI;
    - calculate performance indicators from conformed int.* tables;
    - use map.performance_indicator_method_map for indicator names, groups,
      calculation descriptions, target direction, reporting units, and display order;
    - keep denominator and review caveats visible so performance results are explainable.

    Main sources:
    - int.incidents;
    - int.claims;
    - int.injury_management_cases;
    - int.hr_fte_reference;
    - int.conformance_assessments;
    - int.reporting_obligations;
    - dbo.vw_financial_assets_liabilities;
    - map.performance_indicator_method_map.

    Important:
    - serious injury incidence rate uses FTE as denominator;
    - return-to-work rate uses cases requiring return-to-work tracking as denominator;
    - average days lost uses lost-time claims as denominator;
    - obligation timeliness uses obligations due as denominator;
    - asset-to-liability ratio uses curated financial statement view outputs;
    - this is performance reporting, not actuarial certification.
*/

CREATE OR ALTER VIEW dbo.vw_statement_of_performance AS
WITH serious_injury_inputs AS (
    SELECT
        reporting_period,
        COUNT(*) AS incident_count,
        SUM(CASE WHEN serious_incident_flag = 1 THEN 1 ELSE 0 END) AS serious_incident_count
    FROM int.incidents
    GROUP BY
        reporting_period
),
fte_inputs AS (
    SELECT
        reporting_period,
        SUM(fte) AS total_fte
    FROM int.hr_fte_reference
    GROUP BY
        reporting_period
),
return_to_work_inputs AS (
    SELECT
        reporting_period,
        SUM(CASE WHEN return_to_work_plan_required_flag = 1 THEN 1 ELSE 0 END)
            AS rtw_plan_required_count,
        SUM(CASE WHEN return_to_work_achieved_flag = 1 THEN 1 ELSE 0 END)
            AS rtw_achieved_count
    FROM int.injury_management_cases
    GROUP BY
        reporting_period
),
lost_time_inputs AS (
    SELECT
        reporting_period,
        SUM(CASE WHEN lost_time_flag = 1 THEN 1 ELSE 0 END) AS lost_time_claim_count,
        SUM(CASE WHEN lost_time_flag = 1 THEN days_lost_to_date ELSE 0 END)
            AS total_days_lost
    FROM int.claims
    GROUP BY
        reporting_period
),
conformance_inputs AS (
    SELECT
        reporting_period,

        AVG(CASE
                WHEN assessment_type = 'Claims Management'
                THEN conformance_score
            END) AS claims_management_score,

        AVG(CASE
                WHEN assessment_type = 'Claims Management'
                THEN target_score
            END) AS claims_management_target_score,

        AVG(CASE
                WHEN assessment_type = 'Rehabilitation Management'
                THEN conformance_score
            END) AS rehabilitation_score,

        AVG(CASE
                WHEN assessment_type = 'Rehabilitation Management'
                THEN target_score
            END) AS rehabilitation_target_score
    FROM int.conformance_assessments
    GROUP BY
        reporting_period
),
obligation_inputs AS (
    SELECT
        reporting_period,
        SUM(CASE WHEN due_date <= extract_date THEN 1 ELSE 0 END)
            AS obligations_due_count,
        SUM(CASE
                WHEN due_date <= extract_date
                 AND submitted_on_time_flag = 1
                THEN 1
                ELSE 0
            END) AS obligations_submitted_on_time_count
    FROM int.reporting_obligations
    GROUP BY
        reporting_period
),
financial_inputs AS (
    SELECT
        reporting_period,
        SUM(CASE
                WHEN statement_section = 'Current Receivables'
                THEN statement_amount
                ELSE 0
            END) AS financial_assets_amount,
        SUM(CASE
                WHEN statement_line = 'Outstanding Claims Liability'
                THEN statement_amount
                ELSE 0
            END) AS outstanding_claims_liability_amount
    FROM dbo.vw_financial_assets_liabilities
    GROUP BY
        reporting_period
),
reporting_periods AS (
    SELECT reporting_period FROM serious_injury_inputs
    UNION
    SELECT reporting_period FROM fte_inputs
    UNION
    SELECT reporting_period FROM return_to_work_inputs
    UNION
    SELECT reporting_period FROM lost_time_inputs
    UNION
    SELECT reporting_period FROM conformance_inputs
    UNION
    SELECT reporting_period FROM obligation_inputs
    UNION
    SELECT reporting_period FROM financial_inputs
),
indicator_results AS (
    SELECT
        rp.reporting_period,
        'PI_SERIOUS_INJURY_RATE' AS indicator_code,
        CAST(s.serious_incident_count AS DECIMAL(18, 4)) AS numerator_value,
        CAST(f.total_fte AS DECIMAL(18, 4)) AS denominator_value,
        CAST(
            s.serious_incident_count * 1000.0 / NULLIF(f.total_fte, 0)
            AS DECIMAL(18, 4)
        ) AS actual_value,
        NULL AS target_value
    FROM reporting_periods AS rp
    LEFT JOIN serious_injury_inputs AS s
        ON rp.reporting_period = s.reporting_period
    LEFT JOIN fte_inputs AS f
        ON rp.reporting_period = f.reporting_period

    UNION ALL

    SELECT
        reporting_period,
        'PI_RTW_RATE',
        CAST(rtw_achieved_count AS DECIMAL(18, 4)),
        CAST(rtw_plan_required_count AS DECIMAL(18, 4)),
        CAST(
            rtw_achieved_count * 1.0 / NULLIF(rtw_plan_required_count, 0)
            AS DECIMAL(18, 4)
        ),
        NULL
    FROM return_to_work_inputs

    UNION ALL

    SELECT
        reporting_period,
        'PI_AVG_DAYS_LOST',
        CAST(total_days_lost AS DECIMAL(18, 4)),
        CAST(lost_time_claim_count AS DECIMAL(18, 4)),
        CAST(
            total_days_lost * 1.0 / NULLIF(lost_time_claim_count, 0)
            AS DECIMAL(18, 4)
        ),
        NULL
    FROM lost_time_inputs

    UNION ALL

    SELECT
        reporting_period,
        'PI_CLAIMS_CONFORMANCE',
        CAST(claims_management_score AS DECIMAL(18, 4)),
        CAST(claims_management_target_score AS DECIMAL(18, 4)),
        CAST(claims_management_score AS DECIMAL(18, 4)),
        CAST(claims_management_target_score AS DECIMAL(18, 4))
    FROM conformance_inputs

    UNION ALL

    SELECT
        reporting_period,
        'PI_REHAB_CONFORMANCE',
        CAST(rehabilitation_score AS DECIMAL(18, 4)),
        CAST(rehabilitation_target_score AS DECIMAL(18, 4)),
        CAST(rehabilitation_score AS DECIMAL(18, 4)),
        CAST(rehabilitation_target_score AS DECIMAL(18, 4))
    FROM conformance_inputs

    UNION ALL

    SELECT
        reporting_period,
        'PI_ASSET_LIABILITY_RATIO',
        CAST(financial_assets_amount AS DECIMAL(18, 4)),
        CAST(outstanding_claims_liability_amount AS DECIMAL(18, 4)),
        CAST(
            financial_assets_amount
            / NULLIF(outstanding_claims_liability_amount, 0)
            AS DECIMAL(18, 4)
        ),
        NULL
    FROM financial_inputs

    UNION ALL

    SELECT
        reporting_period,
        'PI_OBLIGATIONS_ON_TIME',
        CAST(obligations_submitted_on_time_count AS DECIMAL(18, 4)),
        CAST(obligations_due_count AS DECIMAL(18, 4)),
        CAST(
            obligations_submitted_on_time_count * 1.0
            / NULLIF(obligations_due_count, 0)
            AS DECIMAL(18, 4)
        ),
        NULL
    FROM obligation_inputs
)
SELECT
    r.reporting_period,
    m.indicator_code,
    m.indicator_name,
    m.indicator_group,
    m.numerator_definition,
    m.denominator_definition,
    m.calculation_method,
    m.target_direction,
    m.reporting_unit,
    m.display_order,

    r.numerator_value,
    r.denominator_value,
    r.actual_value,
    r.target_value,

    CASE
        WHEN r.denominator_value IS NULL OR r.denominator_value = 0 THEN 1
        ELSE 0
    END AS denominator_review_required_flag,

    CASE
        WHEN r.actual_value IS NULL THEN 'Review'
        WHEN r.target_value IS NULL THEN 'Reported'
        WHEN m.target_direction = 'Higher is better'
             AND r.actual_value >= r.target_value THEN 'Meets target'
        WHEN m.target_direction = 'Lower is better'
             AND r.actual_value <= r.target_value THEN 'Meets target'
        ELSE 'Below target'
    END AS performance_status
FROM indicator_results AS r
INNER JOIN map.performance_indicator_method_map AS m
    ON r.indicator_code = m.indicator_code
WHERE m.active_flag = 1;
GO


DECLARE @reporting_period NVARCHAR(20) = '2025-06';

SELECT
    'dbo.vw_statement_of_performance' AS validation_area,
    COUNT(*) AS row_count,
    SUM(CASE WHEN denominator_review_required_flag = 1 THEN 1 ELSE 0 END)
        AS denominator_review_required_count,
    SUM(CASE WHEN performance_status = 'Review' THEN 1 ELSE 0 END)
        AS performance_review_count,
    SUM(CASE WHEN performance_status = 'Meets target' THEN 1 ELSE 0 END)
        AS meets_target_count,
    SUM(CASE WHEN performance_status = 'Below target' THEN 1 ELSE 0 END)
        AS below_target_count,
    SUM(CASE WHEN performance_status = 'Reported' THEN 1 ELSE 0 END)
        AS reported_count
FROM dbo.vw_statement_of_performance
WHERE reporting_period = @reporting_period;
GO

DECLARE @reporting_period NVARCHAR(20) = '2025-06';

SELECT
    indicator_code,
    indicator_name,
    indicator_group,
    numerator_value,
    denominator_value,
    actual_value,
    target_value,
    reporting_unit,
    target_direction,
    denominator_review_required_flag,
    performance_status
FROM dbo.vw_statement_of_performance
WHERE reporting_period = @reporting_period
ORDER BY
    display_order,
    indicator_code;
GO
