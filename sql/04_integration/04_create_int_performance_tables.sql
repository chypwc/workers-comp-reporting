USE WorkersCompReporting;
GO

/*
    Conformed HR/FTE reference table.

    Purpose:
    - keeps one row per workplace/FTE reporting grain;
    - provides official headcount and FTE denominators for performance indicators;
    - supports serious injury incidence rates, agency comparisons, and Power BI filters;
    - keeps organisation keys while excluding worker-level identifiers.

    Important:
    - this table is official workforce denominator data.
    - worker_reference can be used for detail checks, but FTE reporting should use this table.
*/

IF OBJECT_ID('int.hr_fte_reference', 'U') IS NOT NULL
    DROP TABLE int.hr_fte_reference;
GO

CREATE TABLE int.hr_fte_reference (
    agency_key INT NULL,
    business_unit_key INT NULL,
    workplace_key INT NULL,

    raw_record_id BIGINT NOT NULL,
    load_batch_id INT NULL,

    financial_year NVARCHAR(20) NULL,
    period NVARCHAR(20) NULL,

    headcount INT NULL,
    fte DECIMAL(10, 2) NULL,

    fte_per_headcount DECIMAL(10, 4) NULL,

    source_system NVARCHAR(200) NULL,
    extract_date DATE NULL,
    reporting_period NVARCHAR(20) NULL,
    source_file_name NVARCHAR(260) NULL,
    loaded_at DATETIME2(0) NULL
);
GO

INSERT INTO int.hr_fte_reference (
    agency_key,
    business_unit_key,
    workplace_key,

    raw_record_id,
    load_batch_id,

    financial_year,
    period,

    headcount,
    fte,
    fte_per_headcount,

    source_system,
    extract_date,
    reporting_period,
    source_file_name,
    loaded_at
)
SELECT
    h.agency_key,
    h.business_unit_key,
    h.workplace_key,

    h.raw_record_id,
    h.load_batch_id,

    h.financial_year,
    h.period,

    h.headcount,
    h.fte,

    CASE
        WHEN h.headcount > 0
        THEN CAST(h.fte AS DECIMAL(10, 4)) / h.headcount
        ELSE NULL
    END AS fte_per_headcount,

    h.source_system,
    h.extract_date,
    h.reporting_period,
    h.source_file_name,
    h.loaded_at
FROM stg.hr_fte_reference AS h
WHERE h.workplace_key IS NOT NULL;
GO



/*
    Validate int.hr_fte_reference.
*/

SELECT
    'int.hr_fte_reference row count' AS check_name,
    COUNT(*) AS check_value
FROM int.hr_fte_reference

UNION ALL

SELECT
    'stg.hr_fte_reference row count with workplace_key',
    COUNT(*)
FROM stg.hr_fte_reference
WHERE workplace_key IS NOT NULL

UNION ALL

SELECT
    'missing agency key rows',
    COUNT(*)
FROM int.hr_fte_reference
WHERE agency_key IS NULL

UNION ALL

SELECT
    'missing business unit key rows',
    COUNT(*)
FROM int.hr_fte_reference
WHERE business_unit_key IS NULL

UNION ALL

SELECT
    'missing workplace key rows',
    COUNT(*)
FROM int.hr_fte_reference
WHERE workplace_key IS NULL

UNION ALL

SELECT
    'zero or negative headcount rows',
    COUNT(*)
FROM int.hr_fte_reference
WHERE headcount <= 0

UNION ALL

SELECT
    'zero or negative FTE rows',
    COUNT(*)
FROM int.hr_fte_reference
WHERE fte <= 0

UNION ALL

SELECT
    'FTE greater than headcount rows',
    COUNT(*)
FROM int.hr_fte_reference
WHERE fte > headcount;
GO

SELECT
    financial_year,
    period,
    COUNT(*) AS workplace_row_count,
    SUM(headcount) AS headcount_total,
    SUM(fte) AS fte_total,
    AVG(fte_per_headcount) AS average_fte_per_headcount
FROM int.hr_fte_reference
GROUP BY
    financial_year,
    period
ORDER BY
    financial_year,
    period;
GO



/*
    Conformed-layer validation.

    Purpose:
    - confirms all expected int tables exist and have rows;
    - checks key coverage at the conformed layer;
    - checks that direct worker identifiers are not present in reporting-ready int tables.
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
    UNION ALL
    SELECT 'int.general_ledger_mapped', COUNT(*) FROM int.general_ledger_mapped
    UNION ALL
    SELECT 'int.budget_mapped', COUNT(*) FROM int.budget_mapped
    UNION ALL
    SELECT 'int.investment_income_mapped', COUNT(*) FROM int.investment_income_mapped
    UNION ALL
    SELECT 'int.claim_liability_valuation', COUNT(*) FROM int.claim_liability_valuation
    UNION ALL
    SELECT 'int.reporting_requests', COUNT(*) FROM int.reporting_requests
    UNION ALL
    SELECT 'int.reporting_obligations', COUNT(*) FROM int.reporting_obligations
    UNION ALL
    SELECT 'int.conformance_assessments', COUNT(*) FROM int.conformance_assessments
    UNION ALL
    SELECT 'int.hr_fte_reference', COUNT(*) FROM int.hr_fte_reference
) AS int_row_counts
ORDER BY
    table_name;
GO

SELECT
    check_name,
    issue_count
FROM (
    SELECT 'int.claims missing claim_key' AS check_name, COUNT(*) AS issue_count FROM int.claims WHERE claim_key IS NULL
    UNION ALL
    SELECT 'int.incidents missing incident_key', COUNT(*) FROM int.incidents WHERE incident_key IS NULL
    UNION ALL
    SELECT 'int.claim_status_history missing status history key', COUNT(*) FROM int.claim_status_history WHERE claim_status_history_key IS NULL
    UNION ALL
    SELECT 'int.injury_management_cases missing case_key', COUNT(*) FROM int.injury_management_cases WHERE case_key IS NULL
    UNION ALL
    SELECT 'int.claim_payments missing payment_key', COUNT(*) FROM int.claim_payments WHERE payment_key IS NULL
    UNION ALL
    SELECT 'int.general_ledger_mapped missing ledger_key', COUNT(*) FROM int.general_ledger_mapped WHERE ledger_key IS NULL
    UNION ALL
    SELECT 'int.budget_mapped missing budget_key', COUNT(*) FROM int.budget_mapped WHERE budget_key IS NULL
    UNION ALL
    SELECT 'int.investment_income_mapped missing investment_income_key', COUNT(*) FROM int.investment_income_mapped WHERE investment_income_key IS NULL
    UNION ALL
    SELECT 'int.claim_liability_valuation missing valuation_key', COUNT(*) FROM int.claim_liability_valuation WHERE valuation_key IS NULL
    UNION ALL
    SELECT 'int.reporting_requests missing reporting_request_key', COUNT(*) FROM int.reporting_requests WHERE reporting_request_key IS NULL
    UNION ALL
    SELECT 'int.reporting_obligations missing reporting_obligation_key', COUNT(*) FROM int.reporting_obligations WHERE reporting_obligation_key IS NULL
    UNION ALL
    SELECT 'int.conformance_assessments missing conformance_assessment_key', COUNT(*) FROM int.conformance_assessments WHERE conformance_assessment_key IS NULL
    UNION ALL
    SELECT 'int.hr_fte_reference missing workplace_key', COUNT(*) FROM int.hr_fte_reference WHERE workplace_key IS NULL
) AS key_checks
ORDER BY
    check_name;
GO

SELECT
    TABLE_SCHEMA,
    TABLE_NAME,
    COLUMN_NAME
FROM INFORMATION_SCHEMA.COLUMNS
WHERE TABLE_SCHEMA = 'int'
  AND COLUMN_NAME IN (
      'source_worker_id',
      'employee_number',
      'worker_surrogate_id',
      'claim_number'
  )
ORDER BY
    TABLE_NAME,
    COLUMN_NAME;
GO
