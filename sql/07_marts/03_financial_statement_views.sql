USE WorkersCompReporting;
GO

/*
    Financial statement views.

    Purpose:
    - create annual-report-style financial views for the Excel financial pack;
    - use curated int.* finance tables, not raw extracts;
    - keep review and reconciliation caveats visible;
    - support income and expenses, assets and liabilities, cash flows,
      budget variance, outstanding claims liability, and valuation reconciliation.

    Main sources:
    - int.general_ledger_mapped;
    - int.budget_mapped;
    - int.investment_income_mapped;
    - int.claim_liability_valuation;
    - recon.reconciliation_run;
    - recon.reconciliation_result.

    Important:
    - statement_amount and statement_budget_amount are already reporting-adjusted.
    - investment income comes from its own conformed table.
    - valuation outputs support financial reporting; they are not certified actuarial valuation.
*/

CREATE OR ALTER VIEW dbo.vw_financial_income_expenses AS
WITH ledger_lines AS (
    SELECT
        reporting_period,
        financial_year,
        statement_name,
        statement_section,
        statement_line,
        statement_display_order,

        COUNT(*) AS source_row_count,
        SUM(statement_amount) AS actual_amount,

        SUM(CASE
                WHEN classification_review_required_flag = 1 THEN 1
                ELSE 0
            END) AS review_required_row_count
    FROM int.general_ledger_mapped
    WHERE statement_name = 'Income and Expenses'
    GROUP BY
        reporting_period,
        financial_year,
        statement_name,
        statement_section,
        statement_line,
        statement_display_order
),
investment_income_lines AS (
    SELECT
        reporting_period,
        financial_year,
        statement_name,
        statement_section,
        statement_line,
        statement_display_order,

        COUNT(*) AS source_row_count,
        SUM(statement_income_amount) AS actual_amount,

        SUM(CASE
                WHEN classification_review_required_flag = 1 THEN 1
                ELSE 0
            END) AS review_required_row_count
    FROM int.investment_income_mapped
    WHERE statement_name = 'Income and Expenses'
    GROUP BY
        reporting_period,
        financial_year,
        statement_name,
        statement_section,
        statement_line,
        statement_display_order
)
SELECT
    reporting_period,
    financial_year,
    statement_name,
    statement_section,
    statement_line,
    statement_display_order,
    source_row_count,
    actual_amount,
    review_required_row_count,

    CASE
        WHEN review_required_row_count > 0 THEN 1
        ELSE 0
    END AS review_required_flag
FROM ledger_lines

UNION ALL

SELECT
    reporting_period,
    financial_year,
    statement_name,
    statement_section,
    statement_line,
    statement_display_order,
    source_row_count,
    actual_amount,
    review_required_row_count,

    CASE
        WHEN review_required_row_count > 0 THEN 1
        ELSE 0
    END AS review_required_flag
FROM investment_income_lines;
GO



CREATE OR ALTER VIEW dbo.vw_financial_assets_liabilities AS
WITH ledger_lines AS (
    SELECT
        reporting_period,
        financial_year,
        statement_name,
        statement_section,
        statement_line,
        statement_display_order,

        COUNT(*) AS source_row_count,
        SUM(statement_amount) AS statement_amount,

        SUM(CASE
                WHEN classification_review_required_flag = 1 THEN 1
                ELSE 0
            END) AS review_required_row_count
    FROM int.general_ledger_mapped
    WHERE statement_name = 'Assets and Liabilities'
    GROUP BY
        reporting_period,
        financial_year,
        statement_name,
        statement_section,
        statement_line,
        statement_display_order
),
valuation_liability AS (
    SELECT
        reporting_period,
        financial_year,
        'Assets and Liabilities' AS statement_name,
        'Liabilities' AS statement_section,
        'Outstanding Claims Liability' AS statement_line,
        410 AS statement_display_order,

        COUNT(*) AS source_row_count,
        SUM(closing_net_outstanding_liability) AS statement_amount,

        SUM(CASE
                WHEN ABS(closing_net_liability_variance) > 1.00 THEN 1
                ELSE 0
            END) AS review_required_row_count
    FROM int.claim_liability_valuation
    GROUP BY
        reporting_period,
        financial_year
)
SELECT
    reporting_period,
    financial_year,
    statement_name,
    statement_section,
    statement_line,
    statement_display_order,
    source_row_count,
    statement_amount,
    review_required_row_count,

    CASE
        WHEN review_required_row_count > 0 THEN 1
        ELSE 0
    END AS review_required_flag
FROM ledger_lines

UNION ALL

SELECT
    reporting_period,
    financial_year,
    statement_name,
    statement_section,
    statement_line,
    statement_display_order,
    source_row_count,
    statement_amount,
    review_required_row_count,

    CASE
        WHEN review_required_row_count > 0 THEN 1
        ELSE 0
    END AS review_required_flag
FROM valuation_liability;
GO



CREATE OR ALTER VIEW dbo.vw_financial_cash_flows AS
WITH ledger_cash_flow_lines AS (
    SELECT
        reporting_period,
        financial_year,

        CASE
            WHEN statement_section = 'Income' THEN 'Cash inflows'
            WHEN statement_section = 'Expenses' THEN 'Cash outflows'
            ELSE 'Other cash movements'
        END AS cash_flow_section,

        statement_line AS cash_flow_line,

        CASE
            WHEN statement_section = 'Income' THEN statement_display_order
            WHEN statement_section = 'Expenses' THEN statement_display_order + 1000
            ELSE statement_display_order + 2000
        END AS cash_flow_display_order,

        COUNT(*) AS source_row_count,

        SUM(CASE
                WHEN statement_section = 'Expenses' THEN statement_amount * -1
                ELSE statement_amount
            END) AS cash_flow_amount,

        SUM(CASE
                WHEN classification_review_required_flag = 1 THEN 1
                ELSE 0
            END) AS review_required_row_count
    FROM int.general_ledger_mapped
    WHERE statement_name = 'Income and Expenses'
    GROUP BY
        reporting_period,
        financial_year,
        statement_section,
        statement_line,
        statement_display_order
),
investment_cash_flow_lines AS (
    SELECT
        reporting_period,
        financial_year,

        CASE
            WHEN statement_section = 'Income' THEN 'Cash inflows'
            WHEN statement_section = 'Expenses' THEN 'Cash outflows'
            ELSE 'Other cash movements'
        END AS cash_flow_section,

        statement_line AS cash_flow_line,

        CASE
            WHEN statement_section = 'Income' THEN statement_display_order
            WHEN statement_section = 'Expenses' THEN statement_display_order + 1000
            ELSE statement_display_order + 2000
        END AS cash_flow_display_order,

        COUNT(*) AS source_row_count,

        SUM(CASE
                WHEN statement_section = 'Expenses' THEN statement_income_amount * -1
                ELSE statement_income_amount
            END) AS cash_flow_amount,

        SUM(CASE
                WHEN classification_review_required_flag = 1 THEN 1
                ELSE 0
            END) AS review_required_row_count
    FROM int.investment_income_mapped
    WHERE statement_name = 'Income and Expenses'
    GROUP BY
        reporting_period,
        financial_year,
        statement_section,
        statement_line,
        statement_display_order
)
SELECT
    reporting_period,
    financial_year,
    cash_flow_section,
    cash_flow_line,
    cash_flow_display_order,
    source_row_count,
    cash_flow_amount,
    review_required_row_count,

    CASE
        WHEN review_required_row_count > 0 THEN 1
        ELSE 0
    END AS review_required_flag
FROM ledger_cash_flow_lines

UNION ALL

SELECT
    reporting_period,
    financial_year,
    cash_flow_section,
    cash_flow_line,
    cash_flow_display_order,
    source_row_count,
    cash_flow_amount,
    review_required_row_count,

    CASE
        WHEN review_required_row_count > 0 THEN 1
        ELSE 0
    END AS review_required_flag
FROM investment_cash_flow_lines;
GO



DECLARE @reporting_period NVARCHAR(20) = '2025-06';

SELECT
    'vw_financial_income_expenses' AS validation_area,
    COUNT(*) AS row_count,
    SUM(actual_amount) AS total_amount,
    SUM(review_required_row_count) AS review_required_row_count
FROM dbo.vw_financial_income_expenses
WHERE reporting_period = @reporting_period

UNION ALL

SELECT
    'vw_financial_assets_liabilities',
    COUNT(*) AS row_count,
    SUM(statement_amount) AS total_amount,
    SUM(review_required_row_count) AS review_required_row_count
FROM dbo.vw_financial_assets_liabilities
WHERE reporting_period = @reporting_period

UNION ALL

SELECT
    'vw_financial_cash_flows',
    COUNT(*) AS row_count,
    SUM(cash_flow_amount) AS total_amount,
    SUM(review_required_row_count) AS review_required_row_count
FROM dbo.vw_financial_cash_flows
WHERE reporting_period = @reporting_period;
GO


DECLARE @reporting_period NVARCHAR(20) = '2025-06';

SELECT
    'Income and Expenses' AS view_name,
    statement_section AS section_name,
    statement_line AS line_name,
    actual_amount AS amount,
    review_required_flag
FROM dbo.vw_financial_income_expenses
WHERE reporting_period = @reporting_period

UNION ALL

SELECT
    'Assets and Liabilities',
    statement_section,
    statement_line,
    statement_amount,
    review_required_flag
FROM dbo.vw_financial_assets_liabilities
WHERE reporting_period = @reporting_period

UNION ALL

SELECT
    'Cash Flows',
    cash_flow_section,
    cash_flow_line,
    cash_flow_amount,
    review_required_flag
FROM dbo.vw_financial_cash_flows
WHERE reporting_period = @reporting_period
ORDER BY
    view_name,
    section_name,
    line_name;
GO


CREATE OR ALTER VIEW dbo.vw_financial_budget_variance AS
WITH budget_totals AS (
    SELECT
        reporting_period,
        financial_year,
        statement_name,
        statement_section,
        statement_line,
        statement_display_order,

        COUNT(*) AS budget_row_count,
        SUM(statement_budget_amount) AS budget_amount,

        SUM(CASE
                WHEN classification_review_required_flag = 1 THEN 1
                ELSE 0
            END) AS budget_review_required_row_count
    FROM int.budget_mapped
    GROUP BY
        reporting_period,
        financial_year,
        statement_name,
        statement_section,
        statement_line,
        statement_display_order
),
actual_totals AS (
    SELECT
        reporting_period,
        financial_year,
        statement_name,
        statement_section,
        statement_line,
        statement_display_order,

        COUNT(*) AS actual_row_count,
        SUM(statement_amount) AS actual_amount,

        SUM(CASE
                WHEN classification_review_required_flag = 1 THEN 1
                ELSE 0
            END) AS actual_review_required_row_count
    FROM int.general_ledger_mapped
    GROUP BY
        reporting_period,
        financial_year,
        statement_name,
        statement_section,
        statement_line,
        statement_display_order
)
SELECT
    COALESCE(b.reporting_period, a.reporting_period) AS reporting_period,
    COALESCE(b.financial_year, a.financial_year) AS financial_year,
    COALESCE(b.statement_name, a.statement_name) AS statement_name,
    COALESCE(b.statement_section, a.statement_section) AS statement_section,
    COALESCE(b.statement_line, a.statement_line) AS statement_line,
    COALESCE(b.statement_display_order, a.statement_display_order) AS statement_display_order,

    ISNULL(b.budget_row_count, 0) AS budget_row_count,
    ISNULL(a.actual_row_count, 0) AS actual_row_count,

    ISNULL(b.budget_amount, 0) AS budget_amount,
    ISNULL(a.actual_amount, 0) AS actual_amount,
    ISNULL(a.actual_amount, 0) - ISNULL(b.budget_amount, 0) AS variance_amount,

    CASE
        WHEN ISNULL(b.budget_amount, 0) = 0 THEN NULL
        ELSE
            (ISNULL(a.actual_amount, 0) - ISNULL(b.budget_amount, 0))
            / ABS(b.budget_amount)
    END AS variance_percent,

    ISNULL(b.budget_review_required_row_count, 0) AS budget_review_required_row_count,
    ISNULL(a.actual_review_required_row_count, 0) AS actual_review_required_row_count,

    CASE
        WHEN ISNULL(b.budget_review_required_row_count, 0) > 0
          OR ISNULL(a.actual_review_required_row_count, 0) > 0
        THEN 1
        ELSE 0
    END AS review_required_flag
FROM budget_totals AS b
FULL OUTER JOIN actual_totals AS a
    ON b.reporting_period = a.reporting_period
   AND b.financial_year = a.financial_year
   AND b.statement_name = a.statement_name
   AND b.statement_section = a.statement_section
   AND b.statement_line = a.statement_line;
GO


DECLARE @reporting_period NVARCHAR(20) = '2025-06';

SELECT
    'vw_financial_budget_variance' AS validation_area,
    COUNT(*) AS row_count,
    SUM(budget_amount) AS total_budget_amount,
    SUM(actual_amount) AS total_actual_amount,
    SUM(variance_amount) AS total_variance_amount,
    SUM(budget_review_required_row_count) AS budget_review_required_row_count,
    SUM(actual_review_required_row_count) AS actual_review_required_row_count
FROM dbo.vw_financial_budget_variance
WHERE reporting_period = @reporting_period;
GO

DECLARE @reporting_period NVARCHAR(20) = '2025-06';

SELECT
    statement_section,
    statement_line,
    budget_amount,
    actual_amount,
    variance_amount,
    variance_percent,
    review_required_flag
FROM dbo.vw_financial_budget_variance
WHERE reporting_period = @reporting_period
ORDER BY
    statement_display_order,
    statement_line;
GO



CREATE OR ALTER VIEW dbo.vw_outstanding_claims_liability_note AS
SELECT
    reporting_period,
    financial_year,
    valuation_date,
    valuation_basis,
    liability_component_reporting,

    COUNT(*) AS valuation_row_count,

    SUM(paid_claims_amount) AS paid_claims_amount,

    SUM(opening_gross_outstanding_liability) AS opening_gross_outstanding_liability,
    SUM(opening_expected_recoveries) AS opening_expected_recoveries,
    SUM(opening_net_outstanding_liability) AS opening_net_outstanding_liability,

    SUM(closing_gross_outstanding_liability) AS closing_gross_outstanding_liability,
    SUM(closing_expected_recoveries) AS closing_expected_recoveries,
    SUM(closing_net_outstanding_liability) AS closing_net_outstanding_liability,

    SUM(movement_gross_outstanding_liability) AS movement_gross_outstanding_liability,
    SUM(movement_expected_recoveries) AS movement_expected_recoveries,
    SUM(movement_net_outstanding_liability) AS movement_net_outstanding_liability,

    MAX(ABS(opening_net_liability_variance)) AS max_opening_net_liability_variance,
    MAX(ABS(closing_net_liability_variance)) AS max_closing_net_liability_variance,
    MAX(ABS(movement_net_liability_variance)) AS max_movement_net_liability_variance,

    SUM(CASE
            WHEN ABS(opening_net_liability_variance) > 1.00
              OR ABS(closing_net_liability_variance) > 1.00
              OR ABS(movement_net_liability_variance) > 1.00
            THEN 1
            ELSE 0
        END) AS valuation_review_required_row_count,

    CASE
        WHEN SUM(CASE
                    WHEN ABS(opening_net_liability_variance) > 1.00
                      OR ABS(closing_net_liability_variance) > 1.00
                      OR ABS(movement_net_liability_variance) > 1.00
                    THEN 1
                    ELSE 0
                 END) > 0
        THEN 1
        ELSE 0
    END AS review_required_flag,

    MAX(actuarial_support_caveat) AS actuarial_support_caveat
FROM int.claim_liability_valuation
GROUP BY
    reporting_period,
    financial_year,
    valuation_date,
    valuation_basis,
    liability_component_reporting;
GO


DECLARE @reporting_period NVARCHAR(20) = '2025-06';

SELECT
    'vw_outstanding_claims_liability_note' AS validation_area,
    COUNT(*) AS row_count,
    SUM(paid_claims_amount) AS paid_claims_amount,
    SUM(opening_net_outstanding_liability) AS opening_net_outstanding_liability,
    SUM(closing_net_outstanding_liability) AS closing_net_outstanding_liability,
    SUM(movement_net_outstanding_liability) AS movement_net_outstanding_liability,
    SUM(valuation_review_required_row_count) AS valuation_review_required_row_count
FROM dbo.vw_outstanding_claims_liability_note
WHERE reporting_period = @reporting_period;
GO

DECLARE @reporting_period NVARCHAR(20) = '2025-06';

SELECT
    liability_component_reporting,
    valuation_row_count,
    paid_claims_amount,
    opening_net_outstanding_liability,
    closing_net_outstanding_liability,
    movement_net_outstanding_liability,
    max_opening_net_liability_variance,
    max_closing_net_liability_variance,
    max_movement_net_liability_variance,
    review_required_flag,
    actuarial_support_caveat
FROM dbo.vw_outstanding_claims_liability_note
WHERE reporting_period = @reporting_period
ORDER BY
    liability_component_reporting;
GO


CREATE OR ALTER VIEW dbo.vw_actuarial_valuation_reconciliation AS
WITH latest_valuation_run AS (
    SELECT
        reporting_period,
        MAX(reconciliation_run_id) AS reconciliation_run_id
    FROM recon.reconciliation_run
    WHERE reconciliation_category = 'Valuation reconciliation'
    GROUP BY
        reporting_period
)
SELECT
    r.reporting_period,
    r.load_batch_id,
    r.reconciliation_run_id,
    r.reconciliation_run_name,
    r.reconciliation_category,
    r.run_status,
    r.run_started_at,
    r.run_completed_at,
    r.notes,

    rr.reconciliation_result_id,
    rr.reconciliation_id,
    rr.reconciliation_name,
    rr.source_name,
    rr.target_name,
    rr.source_amount,
    rr.target_amount,
    rr.variance_amount,
    rr.tolerance_amount,
    rr.reconciliation_status,
    rr.business_impact,
    rr.recommended_action,
    rr.created_at
FROM latest_valuation_run AS latest
INNER JOIN recon.reconciliation_run AS r
    ON latest.reconciliation_run_id = r.reconciliation_run_id
INNER JOIN recon.reconciliation_result AS rr
    ON r.reconciliation_run_id = rr.reconciliation_run_id;
GO




DECLARE @reporting_period NVARCHAR(20) = '2025-06';

SELECT
    'vw_financial_income_expenses' AS validation_area,
    COUNT(*) AS row_count,
    SUM(actual_amount) AS total_amount,
    SUM(review_required_row_count) AS review_row_count
FROM dbo.vw_financial_income_expenses
WHERE reporting_period = @reporting_period

UNION ALL

SELECT
    'vw_financial_assets_liabilities',
    COUNT(*),
    SUM(statement_amount),
    SUM(review_required_row_count)
FROM dbo.vw_financial_assets_liabilities
WHERE reporting_period = @reporting_period

UNION ALL

SELECT
    'vw_financial_cash_flows',
    COUNT(*),
    SUM(cash_flow_amount),
    SUM(review_required_row_count)
FROM dbo.vw_financial_cash_flows
WHERE reporting_period = @reporting_period

UNION ALL

SELECT
    'vw_financial_budget_variance',
    COUNT(*),
    SUM(variance_amount),
    SUM(budget_review_required_row_count + actual_review_required_row_count)
FROM dbo.vw_financial_budget_variance
WHERE reporting_period = @reporting_period

UNION ALL

SELECT
    'vw_outstanding_claims_liability_note',
    COUNT(*),
    SUM(closing_net_outstanding_liability),
    SUM(valuation_review_required_row_count)
FROM dbo.vw_outstanding_claims_liability_note
WHERE reporting_period = @reporting_period

UNION ALL

SELECT
    'vw_actuarial_valuation_reconciliation',
    COUNT(*),
    SUM(variance_amount),
    SUM(CASE WHEN reconciliation_status = 'Review' THEN 1 ELSE 0 END)
FROM dbo.vw_actuarial_valuation_reconciliation
WHERE reporting_period = @reporting_period;
GO
