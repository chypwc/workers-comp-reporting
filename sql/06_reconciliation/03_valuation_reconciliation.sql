USE WorkersCompReporting;
GO

DECLARE @reporting_period NVARCHAR(20) = '2025-06';
DECLARE @batch_name NVARCHAR(200) = CONCAT(@reporting_period, ' raw extract load');
DECLARE @load_batch_id INT;
DECLARE @reconciliation_run_id INT;

-- Valuation reconciliation is actuarial-support reconciliation only.
-- Small rounding differences are acceptable because valuation extracts often
-- come from spreadsheets or actuarial workbooks.
DECLARE @tolerance_amount DECIMAL(18, 2) = 2.00;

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
    CONCAT(@reporting_period, ' valuation reconciliation'),
    'Valuation reconciliation',
    'Actuarial-support reconciliation comparing paid claims, opening liability, closing liability, and liability movement. This is not a certified actuarial valuation.'
);

SET @reconciliation_run_id = SCOPE_IDENTITY();


WITH payment_totals AS (
    SELECT
        SUM(claim_cost_amount) AS paid_claims_amount
    FROM int.claim_payments
    WHERE load_batch_id = @load_batch_id
      AND payment_reconciliation_include_flag = 1
),
valuation_totals AS (
    SELECT
        SUM(paid_claims_amount) AS valuation_paid_claims_amount,
        SUM(opening_net_outstanding_liability) AS opening_net_outstanding_liability,
        SUM(closing_net_outstanding_liability) AS closing_net_outstanding_liability,
        SUM(movement_net_outstanding_liability) AS movement_net_outstanding_liability
    FROM int.claim_liability_valuation
    WHERE load_batch_id = @load_batch_id
),
calculated_liability_movement AS (
    SELECT
        opening_net_outstanding_liability,
        closing_net_outstanding_liability,
        movement_net_outstanding_liability,
        closing_net_outstanding_liability - opening_net_outstanding_liability AS calculated_movement_net_outstanding_liability
    FROM valuation_totals
),
reconciliation_checks AS (
    SELECT
        'REC-VAL-001' AS reconciliation_id,
        'Paid claims to valuation paid claims amount' AS reconciliation_name,
        'int.claim_payments.claim_cost_amount included for reconciliation' AS source_name,
        'int.claim_liability_valuation.paid_claims_amount' AS target_name,
        CAST(p.paid_claims_amount AS DECIMAL(18, 2)) AS source_amount,
        CAST(v.valuation_paid_claims_amount AS DECIMAL(18, 2)) AS target_amount,
        'Compares payment-derived paid claims with the paid claims amount used in the valuation extract.' AS reconciliation_note
    FROM payment_totals AS p
    CROSS JOIN valuation_totals AS v

    UNION ALL

    SELECT
        'REC-VAL-002',
        'Opening net outstanding liability internal check',
        'opening gross liability less opening expected recoveries',
        'int.claim_liability_valuation.opening_net_outstanding_liability',
        CAST(SUM(opening_gross_outstanding_liability - opening_expected_recoveries) AS DECIMAL(18, 2)),
        CAST(SUM(opening_net_outstanding_liability) AS DECIMAL(18, 2)),
        'Checks that opening net outstanding liability equals opening gross outstanding liability less opening expected recoveries.'
    FROM int.claim_liability_valuation
    WHERE load_batch_id = @load_batch_id

    UNION ALL

    SELECT
        'REC-VAL-003',
        'Closing net outstanding liability internal check',
        'closing gross liability less closing expected recoveries',
        'int.claim_liability_valuation.closing_net_outstanding_liability',
        CAST(SUM(closing_gross_outstanding_liability - closing_expected_recoveries) AS DECIMAL(18, 2)),
        CAST(SUM(closing_net_outstanding_liability) AS DECIMAL(18, 2)),
        'Checks that closing net outstanding liability equals closing gross outstanding liability less closing expected recoveries.'
    FROM int.claim_liability_valuation
    WHERE load_batch_id = @load_batch_id

    UNION ALL

    SELECT
        'REC-VAL-004',
        'Movement in net outstanding liability internal check',
        'closing net outstanding liability less opening net outstanding liability',
        'int.claim_liability_valuation.movement_net_outstanding_liability',
        CAST(c.calculated_movement_net_outstanding_liability AS DECIMAL(18, 2)),
        CAST(c.movement_net_outstanding_liability AS DECIMAL(18, 2)),
        'Checks that movement in net outstanding liability equals closing net outstanding liability less opening net outstanding liability.'
    FROM calculated_liability_movement AS c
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
    source_amount - target_amount AS variance_amount,
    @tolerance_amount,
    CASE
        WHEN ABS(source_amount - target_amount) <= @tolerance_amount THEN 'Pass'
        ELSE 'Review'
    END AS reconciliation_status,
    'Valuation reconciliation differences can affect financial statement notes, claims liability interpretation, and actuarial-support reporting.',
    CONCAT(
        reconciliation_note,
        ' This is an actuarial-support data reconciliation only, not a certified actuarial valuation.'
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

