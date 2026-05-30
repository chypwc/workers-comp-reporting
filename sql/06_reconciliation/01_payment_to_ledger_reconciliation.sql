USE WorkersCompReporting;
GO

DECLARE @reporting_period NVARCHAR(20) = '2025-06';
DECLARE @batch_name NVARCHAR(200) = CONCAT(@reporting_period, ' raw extract load');
DECLARE @load_batch_id INT;
DECLARE @reconciliation_run_id INT;
DECLARE @tolerance_amount DECIMAL(18, 2) = 2.00;

SELECT @load_batch_id = MAX(load_batch_id)
FROM dq.load_batch
WHERE batch_name = @batch_name;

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
    CONCAT(@reporting_period, ' payment to ledger reconciliation'),
    'Payment to ledger',
    'Compares conformed claim payment totals to mapped general ledger totals.'
);

SET @reconciliation_run_id = SCOPE_IDENTITY();

WITH payment_reconciliation_rows AS (
    SELECT
        payment_key,
        raw_record_id,
        payment_amount,
        recovery_amount,
        gst_amount,
        source_payment_id_duplicate_flag,
        source_payment_id_duplicate_sequence_number,
        payment_reconciliation_include_flag
    FROM int.claim_payments
    WHERE load_batch_id = @load_batch_id
),
payment_reconciliation_totals AS (
    SELECT
        SUM(payment_amount) AS gross_payment_amount,
        SUM(recovery_amount) AS recovery_amount,
        SUM(gst_amount) AS gst_amount
    FROM payment_reconciliation_rows
    WHERE payment_reconciliation_include_flag = 1
),
excluded_duplicate_payment_totals AS (
    SELECT
        COUNT(*) AS duplicate_extra_row_count,
        SUM(payment_amount) AS duplicate_extra_payment_amount,
        SUM(recovery_amount) AS duplicate_extra_recovery_amount,
        SUM(gst_amount) AS duplicate_extra_gst_amount
    FROM payment_reconciliation_rows
    WHERE source_payment_id_duplicate_flag = 1
      AND payment_reconciliation_include_flag = 0
),
ledger_totals AS (
    SELECT
        SUM(CASE
                WHEN account_code = '500100'
                THEN net_amount
                ELSE 0
            END) AS ledger_claims_expense,

        SUM(CASE
                WHEN account_code = '599999'
                THEN net_amount
                ELSE 0
            END) AS ledger_legacy_suspense,

        SUM(CASE
                WHEN account_code = '420200'
                THEN ABS(net_amount)
                ELSE 0
            END) AS ledger_claims_recoveries,

        SUM(CASE
                WHEN account_code = '110300'
                THEN net_amount
                ELSE 0
            END) AS ledger_net_gst_receivable
    FROM int.general_ledger_mapped
    WHERE load_batch_id = @load_batch_id
),
reconciliation_checks AS (
    SELECT
        'REC-PAY-LEDGER-001' AS reconciliation_id,
        'Reconciliation-included claim payment gross amount to ledger claims expense including suspense' AS reconciliation_name,
        'int.claim_payments.payment_amount where payment_reconciliation_include_flag = 1' AS source_name,
        'int.general_ledger_mapped Claims Expense plus Legacy Suspense Claims Account' AS target_name,
        CAST(p.gross_payment_amount AS DECIMAL(18, 2)) AS source_amount,
        CAST(l.ledger_claims_expense + l.ledger_legacy_suspense AS DECIMAL(18, 2)) AS target_amount,
        CONCAT(
            'Duplicate extra payment rows excluded: ',
            d.duplicate_extra_row_count,
            '; duplicate extra gross amount: ',
            FORMAT(ISNULL(d.duplicate_extra_payment_amount, 0), 'N2'),
            '; legacy suspense amount included: ',
            FORMAT(ISNULL(l.ledger_legacy_suspense, 0), 'N2'),
            '.'
        ) AS reconciliation_note
    FROM payment_reconciliation_totals AS p
    CROSS JOIN ledger_totals AS l
    CROSS JOIN excluded_duplicate_payment_totals AS d

    UNION ALL

    SELECT
        'REC-PAY-LEDGER-002',
        'Reconciliation-included claim payment recoveries to ledger claims related recoveries',
        'int.claim_payments.recovery_amount where payment_reconciliation_include_flag = 1',
        'int.general_ledger_mapped Claims Related Recoveries',
        CAST(p.recovery_amount AS DECIMAL(18, 2)),
        CAST(l.ledger_claims_recoveries AS DECIMAL(18, 2)),
        CONCAT(
            'Duplicate extra recovery amount excluded: ',
            FORMAT(ISNULL(d.duplicate_extra_recovery_amount, 0), 'N2'),
            '.'
        )
    FROM payment_reconciliation_totals AS p
    CROSS JOIN ledger_totals AS l
    CROSS JOIN excluded_duplicate_payment_totals AS d

    UNION ALL

    SELECT
        'REC-PAY-LEDGER-003',
        'Reconciliation-included claim payment GST to ledger net GST receivable',
        'int.claim_payments.gst_amount where payment_reconciliation_include_flag = 1',
        'int.general_ledger_mapped Net GST Receivable',
        CAST(p.gst_amount AS DECIMAL(18, 2)),
        CAST(l.ledger_net_gst_receivable AS DECIMAL(18, 2)),
        CONCAT(
            'Duplicate extra GST amount excluded: ',
            FORMAT(ISNULL(d.duplicate_extra_gst_amount, 0), 'N2'),
            '.'
        )
    FROM payment_reconciliation_totals AS p
    CROSS JOIN ledger_totals AS l
    CROSS JOIN excluded_duplicate_payment_totals AS d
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
        WHEN ABS(source_amount - target_amount) <= @tolerance_amount
        THEN 'Pass'
        ELSE 'Review'
    END AS reconciliation_status,
    'Payment-to-ledger differences can affect financial reporting, claims cost analysis, and stakeholder confidence.',
    CONCAT(
        reconciliation_note,
        ' If variance exceeds tolerance, investigate duplicate source payment rows, source extract timing, recovery treatment, GST treatment, and ledger account mapping.'
    )
FROM reconciliation_checks;



UPDATE recon.reconciliation_run
SET
    run_completed_at = SYSUTCDATETIME(),
    run_status = 'Completed'
WHERE reconciliation_run_id = @reconciliation_run_id;


SELECT
    r.reconciliation_run_id,
    r.reporting_period,
    r.reconciliation_category,
    rr.reconciliation_id,
    rr.reconciliation_name,
    rr.source_name,
    rr.target_name,
    rr.source_amount,
    rr.target_amount,
    rr.variance_amount,
    rr.tolerance_amount,
    rr.reconciliation_status
FROM recon.reconciliation_result AS rr
INNER JOIN recon.reconciliation_run AS r
    ON rr.reconciliation_run_id = r.reconciliation_run_id
WHERE r.reconciliation_run_id = (
    SELECT MAX(reconciliation_run_id)
    FROM recon.reconciliation_run
    WHERE reconciliation_category = 'Payment to ledger'
)
ORDER BY
    rr.reconciliation_id;
GO

SELECT
    reconciliation_status,
    COUNT(*) AS reconciliation_count,
    SUM(ABS(variance_amount)) AS total_absolute_variance
FROM recon.reconciliation_result
WHERE reconciliation_run_id = (
    SELECT MAX(reconciliation_run_id)
    FROM recon.reconciliation_run
    WHERE reconciliation_category = 'Payment to ledger'
)
GROUP BY
    reconciliation_status;
GO
