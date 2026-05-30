USE WorkersCompReporting;
GO

DECLARE @reporting_period NVARCHAR(20) = '2025-06';
DECLARE @batch_name NVARCHAR(200) = CONCAT(@reporting_period, ' raw extract load');
DECLARE @load_batch_id INT;
DECLARE @reconciliation_run_id INT;

-- Performance indicator reconciliation checks whether the inputs needed for
-- statement-of-performance style measures are complete, sensible, and traceable.
DECLARE @tolerance_amount DECIMAL(18, 2) = 0.00;

SELECT @load_batch_id = MAX(load_batch_id)
FROM dq.load_batch
WHERE batch_name = @batch_name;

IF @load_batch_id IS NULL
BEGIN
    THROW 50001, 'No load batch found for the selected reporting period. Run the raw load batch assignment first.', 1;
END;

INSERT INTO recon.reconciliation_run (
    load_batch_id,
    reporting_period,
    reconciliation_run_name,
    reconciliation_category,
    notes
)
VALUES (
    @load_batch_id,
    @reporting_period,
    CONCAT(@reporting_period, ' performance indicator reconciliation'),
    'Performance indicator reconciliation',
    'Validates inputs for serious injury incidence rate, return-to-work rate, conformance indicators, and reporting obligations completed by due date.'
);

SET @reconciliation_run_id = SCOPE_IDENTITY();


WITH serious_injury_inputs AS (
    SELECT
        COUNT(*) AS total_incident_count,
        SUM(CASE WHEN serious_incident_flag = 1 THEN 1 ELSE 0 END) AS serious_incident_count
    FROM int.incidents
    WHERE load_batch_id = @load_batch_id
),
fte_inputs AS (
    SELECT
        SUM(fte) AS total_fte,
        SUM(headcount) AS total_headcount
    FROM int.hr_fte_reference
    WHERE load_batch_id = @load_batch_id
),
return_to_work_inputs AS (
    SELECT
        SUM(CASE WHEN return_to_work_plan_required_flag = 1 THEN 1 ELSE 0 END) AS rtw_plan_required_count,
        SUM(CASE WHEN return_to_work_achieved_flag = 1 THEN 1 ELSE 0 END) AS rtw_achieved_count
    FROM int.injury_management_cases
    WHERE load_batch_id = @load_batch_id
),
lost_time_inputs AS (
    SELECT
        SUM(CASE WHEN lost_time_flag = 1 THEN 1 ELSE 0 END) AS lost_time_claim_count,
        SUM(CASE WHEN lost_time_flag = 1 THEN days_lost_to_date ELSE 0 END) AS total_days_lost
    FROM int.claims
    WHERE load_batch_id = @load_batch_id
),
conformance_inputs AS (
    SELECT
        SUM(CASE WHEN assessment_type = 'Claims Management' THEN 1 ELSE 0 END) AS claims_management_assessment_count,
        AVG(CASE WHEN assessment_type = 'Claims Management' THEN conformance_score END) AS claims_management_average_score,

        SUM(CASE WHEN assessment_type = 'Rehabilitation Management' THEN 1 ELSE 0 END) AS rehabilitation_assessment_count,
        AVG(CASE WHEN assessment_type = 'Rehabilitation Management' THEN conformance_score END) AS rehabilitation_average_score
    FROM int.conformance_assessments
    WHERE load_batch_id = @load_batch_id
),
obligation_inputs AS (
    SELECT
        SUM(CASE WHEN due_date <= extract_date THEN 1 ELSE 0 END) AS obligations_due_count,
        SUM(CASE WHEN due_date <= extract_date AND submitted_on_time_flag = 1 THEN 1 ELSE 0 END) AS obligations_submitted_on_time_count
    FROM int.reporting_obligations
    WHERE load_batch_id = @load_batch_id
),
reconciliation_checks AS (
    SELECT
        'REC-PI-001' AS reconciliation_id,
        'Serious injury incidence rate numerator cannot exceed incident denominator' AS reconciliation_name,
        'int.incidents serious_incident_flag count' AS source_name,
        'int.incidents total incident count' AS target_name,
        CAST(serious_incident_count AS DECIMAL(18, 2)) AS source_amount,
        CAST(total_incident_count AS DECIMAL(18, 2)) AS target_amount,
        CASE
            WHEN serious_incident_count <= total_incident_count THEN 0
            ELSE serious_incident_count - total_incident_count
        END AS variance_amount,
        'Checks that serious injury rate numerator is not greater than the incident denominator.' AS reconciliation_note
    FROM serious_injury_inputs

    UNION ALL

    SELECT
        'REC-PI-002',
        'Serious injury incidence rate FTE denominator must be populated',
        'int.hr_fte_reference total FTE',
        'Minimum required FTE denominator',
        CAST(total_fte AS DECIMAL(18, 2)),
        CAST(1 AS DECIMAL(18, 2)),
        CASE
            WHEN total_fte > 0 THEN 0
            ELSE 1
        END,
        'Checks that FTE denominator exists for serious injury incidence rate calculation.'
    FROM fte_inputs

    UNION ALL

    SELECT
        'REC-PI-003',
        'Return-to-work achieved count cannot exceed RTW plan denominator',
        'int.injury_management_cases return_to_work_achieved_flag count',
        'int.injury_management_cases return_to_work_plan_required_flag count',
        CAST(rtw_achieved_count AS DECIMAL(18, 2)),
        CAST(rtw_plan_required_count AS DECIMAL(18, 2)),
        CASE
            WHEN rtw_achieved_count <= rtw_plan_required_count THEN 0
            ELSE rtw_achieved_count - rtw_plan_required_count
        END,
        'Checks that return-to-work numerator is not greater than the return-to-work plan denominator.'
    FROM return_to_work_inputs

    UNION ALL

    SELECT
        'REC-PI-004',
        'Average days lost inputs must have lost-time claims and non-negative days lost',
        'int.claims lost-time claim count',
        'int.claims total days lost for lost-time claims',
        CAST(lost_time_claim_count AS DECIMAL(18, 2)),
        CAST(total_days_lost AS DECIMAL(18, 2)),
        CASE
            WHEN lost_time_claim_count > 0 AND total_days_lost >= 0 THEN 0
            ELSE 1
        END,
        'Checks that average days lost can be calculated from lost-time claim count and total days lost.'
    FROM lost_time_inputs

    UNION ALL

    SELECT
        'REC-PI-005',
        'Claims management conformance inputs must be populated',
        'int.conformance_assessments Claims Management count',
        'Minimum required assessment count',
        CAST(claims_management_assessment_count AS DECIMAL(18, 2)),
        CAST(1 AS DECIMAL(18, 2)),
        CASE
            WHEN claims_management_assessment_count > 0
                 AND claims_management_average_score BETWEEN 0 AND 100 THEN 0
            ELSE 1
        END,
        'Checks that claims management conformance has at least one valid assessment score.'
    FROM conformance_inputs

    UNION ALL

    SELECT
        'REC-PI-006',
        'Rehabilitation management conformance inputs must be populated',
        'int.conformance_assessments Rehabilitation Management count',
        'Minimum required assessment count',
        CAST(rehabilitation_assessment_count AS DECIMAL(18, 2)),
        CAST(1 AS DECIMAL(18, 2)),
        CASE
            WHEN rehabilitation_assessment_count > 0
                 AND rehabilitation_average_score BETWEEN 0 AND 100 THEN 0
            ELSE 1
        END,
        'Checks that rehabilitation management conformance has at least one valid assessment score.'
    FROM conformance_inputs

    UNION ALL

    SELECT
        'REC-PI-007',
        'Obligations submitted on time cannot exceed obligations due',
        'int.reporting_obligations submitted_on_time count',
        'int.reporting_obligations due count',
        CAST(obligations_submitted_on_time_count AS DECIMAL(18, 2)),
        CAST(obligations_due_count AS DECIMAL(18, 2)),
        CASE
            WHEN obligations_submitted_on_time_count <= obligations_due_count
                 AND obligations_due_count > 0 THEN 0
            ELSE 1
        END,
        'Checks that obligations completed by due date can be calculated from due and submitted-on-time obligation counts.'
    FROM obligation_inputs
)
INSERT INTO recon.reconciliation_result (
    reconciliation_run_id,
    reconciliation_id,
    reconciliation_name,
    source_name,
    target_name,
    source_amount,
    target_amount,
    variance_amount,
    tolerance_amount,
    reconciliation_status,
    business_impact,
    recommended_action
)
SELECT
    @reconciliation_run_id,
    reconciliation_id,
    reconciliation_name,
    source_name,
    target_name,
    source_amount,
    target_amount,
    variance_amount,
    @tolerance_amount,
    CASE
        WHEN variance_amount <= @tolerance_amount THEN 'Pass'
        ELSE 'Review'
    END AS reconciliation_status,
    'Performance indicator input issues can affect statement-of-performance reporting, Power BI measures, and stakeholder interpretation.',
    CONCAT(
        reconciliation_note,
        ' If this check fails, review source completeness, denominator logic, and the performance indicator methodology map.'
    ) AS recommended_action
FROM reconciliation_checks;



UPDATE recon.reconciliation_run
SET
    run_completed_at = SYSUTCDATETIME(),
    run_status = 'Completed'
WHERE reconciliation_run_id = @reconciliation_run_id;


SELECT
    rr.reconciliation_run_id,
    r.reporting_period,
    r.reconciliation_category,
    rr.reconciliation_id,
    rr.reconciliation_name,
    rr.source_amount,
    rr.target_amount,
    rr.variance_amount,
    rr.tolerance_amount,
    rr.reconciliation_status,
    rr.recommended_action
FROM recon.reconciliation_result AS rr
INNER JOIN recon.reconciliation_run AS r
    ON rr.reconciliation_run_id = r.reconciliation_run_id
WHERE rr.reconciliation_run_id = @reconciliation_run_id
ORDER BY
    rr.reconciliation_id;


SELECT
    reconciliation_status,
    COUNT(*) AS reconciliation_count,
    SUM(ABS(variance_amount)) AS total_absolute_variance
FROM recon.reconciliation_result
WHERE reconciliation_run_id = @reconciliation_run_id
GROUP BY
    reconciliation_status
ORDER BY
    reconciliation_status;
GO
