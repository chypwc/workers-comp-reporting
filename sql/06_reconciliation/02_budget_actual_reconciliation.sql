USE WorkersCompReporting;
GO

DECLARE @reporting_period NVARCHAR(20) = '2025-06';
DECLARE @batch_name NVARCHAR(200) = CONCAT(@reporting_period, ' raw extract load');
DECLARE @load_batch_id INT;
DECLARE @reconciliation_run_id INT;

-- Budget-to-actual is variance analysis, not strict equality.
-- A line is flagged for review if the dollar variance or percentage variance is material.
DECLARE @material_variance_amount DECIMAL(18, 2) = 100000.00;
DECLARE @material_variance_percent DECIMAL(9, 4) = 0.10; -- 10%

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
    CONCAT(@reporting_period, ' budget to actual reconciliation'),
    'Budget to actual',
    'Compares mapped budget amounts to mapped ledger actual amounts by financial statement line. Material variances are flagged for review.'
);

SET @reconciliation_run_id = SCOPE_IDENTITY();



WITH budget_totals AS (
    SELECT
        statement_name,
        statement_section,
        statement_line,
        SUM(statement_budget_amount) AS budget_amount
    FROM int.budget_mapped
    WHERE load_batch_id = @load_batch_id
    GROUP BY
        statement_name,
        statement_section,
        statement_line
),
actual_totals AS (
    SELECT
        statement_name,
        statement_section,
        statement_line,
        SUM(statement_amount) AS actual_amount
    FROM int.general_ledger_mapped
    WHERE load_batch_id = @load_batch_id
    GROUP BY
        statement_name,
        statement_section,
        statement_line
),
budget_actual_lines AS (
    SELECT
        COALESCE(b.statement_name, a.statement_name) AS statement_name,
        COALESCE(b.statement_section, a.statement_section) AS statement_section,
        COALESCE(b.statement_line, a.statement_line) AS statement_line,

        ISNULL(b.budget_amount, 0) AS budget_amount,
        ISNULL(a.actual_amount, 0) AS actual_amount,

        ISNULL(a.actual_amount, 0) - ISNULL(b.budget_amount, 0) AS variance_amount,

        CASE
            WHEN ISNULL(b.budget_amount, 0) = 0 THEN NULL
            ELSE
                (ISNULL(a.actual_amount, 0) - ISNULL(b.budget_amount, 0))
                / ABS(b.budget_amount)
        END AS variance_percent
    FROM budget_totals AS b
    FULL OUTER JOIN actual_totals AS a
        ON b.statement_name = a.statement_name
       AND b.statement_section = a.statement_section
       AND b.statement_line = a.statement_line
),
reconciliation_checks AS (
    SELECT
        CONCAT(
            'REC-BUD-ACT-',
            RIGHT(
                CONCAT(
                    '000',
                    ROW_NUMBER() OVER (
                        ORDER BY statement_name, statement_section, statement_line
                    )
                ),
                3
            )
        ) AS reconciliation_id,

        CONCAT('Budget to actual - ', statement_line) AS reconciliation_name,
        'int.budget_mapped.statement_budget_amount' AS source_name,
        'int.general_ledger_mapped.statement_amount' AS target_name,

        CAST(budget_amount AS DECIMAL(18, 2)) AS source_amount,
        CAST(actual_amount AS DECIMAL(18, 2)) AS target_amount,
        CAST(variance_amount AS DECIMAL(18, 2)) AS variance_amount,
        variance_percent,

        CASE
            WHEN budget_amount = 0 AND actual_amount <> 0 THEN 'Review'
            WHEN ABS(variance_amount) >= @material_variance_amount THEN 'Review'
            WHEN variance_percent IS NOT NULL
                 AND ABS(variance_percent) >= @material_variance_percent THEN 'Review'
            ELSE 'Pass'
        END AS reconciliation_status
    FROM budget_actual_lines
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
    @material_variance_amount AS tolerance_amount,
    reconciliation_status,
        CASE
        WHEN source_amount = 0 AND target_amount <> 0
            THEN 'Actual activity exists against a zero-budget statement line. This may indicate an unbudgeted item, suspense account activity, timing difference, or mapping issue.'
        ELSE 'Material budget-to-actual variances can affect financial monitoring, executive reporting, annual-report-style analysis, and stakeholder advice.'
    END AS business_impact,

    CASE
        WHEN source_amount = 0 AND target_amount <> 0
            THEN 'Review whether this zero-budget actual is expected. Check ledger mapping, suspense account treatment, source extract timing, and whether the item should have a budget allocation.'
        ELSE CONCAT(
            'Review budget phasing, ledger mapping, source extract timing, suspense accounts, and whether the budget is monthly, year-to-date, or full-year. ',
            'Variance percent: ',
            FORMAT(variance_percent, 'P1'),
            '.'
        )
    END AS recommended_action
FROM reconciliation_checks;


UPDATE recon.reconciliation_run
SET
    run_completed_at = SYSUTCDATETIME(),
    run_status = 'Completed'
WHERE reconciliation_run_id = @reconciliation_run_id;


SELECT
    r.reconciliation_run_id,
    run.reporting_period,
    run.reconciliation_category,
    r.reconciliation_id,
    r.reconciliation_name,
    r.source_amount AS budget_amount,
    r.target_amount AS actual_amount,
    r.variance_amount AS actual_minus_budget_variance,
    r.tolerance_amount AS material_variance_threshold,
    r.reconciliation_status,
    r.recommended_action
FROM recon.reconciliation_result AS r
INNER JOIN recon.reconciliation_run AS run
    ON r.reconciliation_run_id = run.reconciliation_run_id
WHERE r.reconciliation_run_id = @reconciliation_run_id
ORDER BY
    r.reconciliation_id;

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
