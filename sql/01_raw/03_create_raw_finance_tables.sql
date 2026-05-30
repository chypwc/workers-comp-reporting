USE WorkersCompReporting;
GO

/*
    Raw finance, budget, investment income, and valuation tables.

    These tables preserve source-shaped finance extracts. Numeric and date
    values remain text in raw tables so staging can handle conversion,
    validation, and exception reporting explicitly.
*/

IF OBJECT_ID('raw.general_ledger', 'U') IS NULL
BEGIN
    CREATE TABLE raw.general_ledger (
        raw_record_id BIGINT IDENTITY(1,1) NOT NULL PRIMARY KEY,

        source_gl_id NVARCHAR(50) NULL,
        journal_id NVARCHAR(50) NULL,
        financial_year NVARCHAR(20) NULL,
        account_code NVARCHAR(50) NULL,
        account_name_raw NVARCHAR(250) NULL,
        cost_centre_code NVARCHAR(100) NULL,
        agency_source_code NVARCHAR(50) NULL,
        business_unit_source_code NVARCHAR(50) NULL,
        fund_code NVARCHAR(50) NULL,
        posting_date NVARCHAR(50) NULL,
        period NVARCHAR(20) NULL,
        debit_amount NVARCHAR(50) NULL,
        credit_amount NVARCHAR(50) NULL,
        net_amount NVARCHAR(50) NULL,
        transaction_description NVARCHAR(500) NULL,
        source_system NVARCHAR(200) NULL,
        extract_date NVARCHAR(50) NULL,
        reporting_period NVARCHAR(20) NULL,
        source_file_name NVARCHAR(260) NULL,

        load_batch_id INT NULL,
        loaded_at DATETIME2(0) NOT NULL DEFAULT SYSUTCDATETIME(),
        source_sheet_name NVARCHAR(128) NULL,
        source_row_number INT NULL,
        source_file_hash NVARCHAR(128) NULL,
        load_status NVARCHAR(50) NOT NULL DEFAULT 'Loaded'
    );
END;
GO

IF OBJECT_ID('raw.investment_income', 'U') IS NULL
BEGIN
    CREATE TABLE raw.investment_income (
        raw_record_id BIGINT IDENTITY(1,1) NOT NULL PRIMARY KEY,

        source_investment_id NVARCHAR(50) NULL,
        financial_year NVARCHAR(20) NULL,
        period NVARCHAR(20) NULL,
        transaction_date NVARCHAR(50) NULL,
        posting_date NVARCHAR(50) NULL,
        investment_account_code NVARCHAR(50) NULL,
        investment_account_name_raw NVARCHAR(250) NULL,
        income_category_raw NVARCHAR(150) NULL,
        income_amount NVARCHAR(50) NULL,
        fund_code NVARCHAR(50) NULL,
        source_system NVARCHAR(200) NULL,
        extract_date NVARCHAR(50) NULL,
        reporting_period NVARCHAR(20) NULL,
        source_file_name NVARCHAR(260) NULL,

        load_batch_id INT NULL,
        loaded_at DATETIME2(0) NOT NULL DEFAULT SYSUTCDATETIME(),
        source_sheet_name NVARCHAR(128) NULL,
        source_row_number INT NULL,
        source_file_hash NVARCHAR(128) NULL,
        load_status NVARCHAR(50) NOT NULL DEFAULT 'Loaded'
    );
END;
GO

IF OBJECT_ID('raw.budget_extract', 'U') IS NULL
BEGIN
    CREATE TABLE raw.budget_extract (
        raw_record_id BIGINT IDENTITY(1,1) NOT NULL PRIMARY KEY,

        source_budget_id NVARCHAR(50) NULL,
        financial_year NVARCHAR(20) NULL,
        period NVARCHAR(20) NULL,
        account_code NVARCHAR(50) NULL,
        account_name_raw NVARCHAR(250) NULL,
        cost_centre_code NVARCHAR(100) NULL,
        agency_source_code NVARCHAR(50) NULL,
        business_unit_source_code NVARCHAR(50) NULL,
        fund_code NVARCHAR(50) NULL,
        budget_amount NVARCHAR(50) NULL,
        budget_version NVARCHAR(100) NULL,
        source_system NVARCHAR(200) NULL,
        extract_date NVARCHAR(50) NULL,
        reporting_period NVARCHAR(20) NULL,
        source_file_name NVARCHAR(260) NULL,

        load_batch_id INT NULL,
        loaded_at DATETIME2(0) NOT NULL DEFAULT SYSUTCDATETIME(),
        source_sheet_name NVARCHAR(128) NULL,
        source_row_number INT NULL,
        source_file_hash NVARCHAR(128) NULL,
        load_status NVARCHAR(50) NOT NULL DEFAULT 'Loaded'
    );
END;
GO

IF OBJECT_ID('raw.claim_liability_valuation', 'U') IS NULL
BEGIN
    CREATE TABLE raw.claim_liability_valuation (
        raw_record_id BIGINT IDENTITY(1,1) NOT NULL PRIMARY KEY,

        source_valuation_id NVARCHAR(50) NULL,
        valuation_date NVARCHAR(50) NULL,
        financial_year NVARCHAR(20) NULL,
        accident_year NVARCHAR(50) NULL,
        claim_cohort NVARCHAR(200) NULL,
        liability_component_raw NVARCHAR(150) NULL,
        paid_claims_amount NVARCHAR(50) NULL,
        paid_recoveries NVARCHAR(50) NULL,
        opening_gross_outstanding_liability NVARCHAR(50) NULL,
        opening_expected_recoveries NVARCHAR(50) NULL,
        opening_net_outstanding_liability NVARCHAR(50) NULL,
        gross_outstanding_liability NVARCHAR(50) NULL,
        expected_recoveries NVARCHAR(50) NULL,
        net_outstanding_liability NVARCHAR(50) NULL,
        movement_net_outstanding_liability NVARCHAR(50) NULL,
        discount_rate NVARCHAR(50) NULL,
        inflation_rate NVARCHAR(50) NULL,
        source_system NVARCHAR(200) NULL,
        extract_date NVARCHAR(50) NULL,
        reporting_period NVARCHAR(20) NULL,
        source_file_name NVARCHAR(260) NULL,

        load_batch_id INT NULL,
        loaded_at DATETIME2(0) NOT NULL DEFAULT SYSUTCDATETIME(),
        source_sheet_name NVARCHAR(128) NULL,
        source_row_number INT NULL,
        source_file_hash NVARCHAR(128) NULL,
        load_status NVARCHAR(50) NOT NULL DEFAULT 'Loaded'
    );
END;
GO

SELECT
    s.name AS schema_name,
    t.name AS table_name
FROM sys.tables AS t
INNER JOIN sys.schemas AS s
    ON t.schema_id = s.schema_id
WHERE s.name = 'raw'
  AND t.name IN (
      'general_ledger',
      'investment_income',
      'budget_extract',
      'claim_liability_valuation'
)
ORDER BY t.name;
GO

DECLARE @reporting_period NVARCHAR(20) = '2025-06';
DECLARE @extract_date DATE = '2025-07-03';
DECLARE @reporting_period_token NVARCHAR(10) = REPLACE(@reporting_period, '-', '');
DECLARE @extract_date_token NVARCHAR(10) = FORMAT(@extract_date, 'yyyyMMdd');
DECLARE @sql NVARCHAR(MAX);

IF OBJECT_ID('raw.src_general_ledger', 'SN') IS NOT NULL
    DROP SYNONYM raw.src_general_ledger;

SET @sql = N'CREATE SYNONYM raw.src_general_ledger FOR raw.'
    + QUOTENAME(N'general_ledger_' + @reporting_period_token + N'_' + @extract_date_token);
EXEC sys.sp_executesql @sql;

IF OBJECT_ID('raw.src_investment_income', 'SN') IS NOT NULL
    DROP SYNONYM raw.src_investment_income;

SET @sql = N'CREATE SYNONYM raw.src_investment_income FOR raw.'
    + QUOTENAME(N'investment_income_' + @reporting_period_token + N'_' + @extract_date_token);
EXEC sys.sp_executesql @sql;

IF OBJECT_ID('raw.src_budget_extract', 'SN') IS NOT NULL
    DROP SYNONYM raw.src_budget_extract;

SET @sql = N'CREATE SYNONYM raw.src_budget_extract FOR raw.'
    + QUOTENAME(N'budget_extract_' + @reporting_period_token + N'_' + @extract_date_token);
EXEC sys.sp_executesql @sql;

IF OBJECT_ID('raw.src_claim_liability_valuation', 'SN') IS NOT NULL
    DROP SYNONYM raw.src_claim_liability_valuation;

SET @sql = N'CREATE SYNONYM raw.src_claim_liability_valuation FOR raw.'
    + QUOTENAME(N'claim_liability_valuation_' + @reporting_period_token + N'_' + @extract_date_token);
EXEC sys.sp_executesql @sql;
GO

INSERT INTO raw.general_ledger (
    source_gl_id,
    journal_id,
    financial_year,
    account_code,
    account_name_raw,
    cost_centre_code,
    agency_source_code,
    business_unit_source_code,
    fund_code,
    posting_date,
    period,
    debit_amount,
    credit_amount,
    net_amount,
    transaction_description,
    source_system,
    extract_date,
    reporting_period,
    source_file_name,
    source_sheet_name,
    source_row_number,
    load_status
)
SELECT
    source_gl_id,
    journal_id,
    financial_year,
    account_code,
    account_name_raw,
    cost_centre_code,
    agency_source_code,
    business_unit_source_code,
    fund_code,
    CONVERT(NVARCHAR(50), posting_date, 23),
    period,
    CAST(debit_amount AS NVARCHAR(50)),
    CAST(credit_amount AS NVARCHAR(50)),
    CAST(net_amount AS NVARCHAR(50)),
    transaction_description,
    source_system,
    CONVERT(NVARCHAR(50), extract_date, 23),
    reporting_period,
    source_file_name,
    'Data',
    generated_source_row_number,
    'Loaded'
FROM (
    SELECT
        *,
        ROW_NUMBER() OVER (ORDER BY source_gl_id) AS generated_source_row_number
    FROM raw.src_general_ledger
) AS source_rows
WHERE NOT EXISTS (
    SELECT 1
    FROM raw.general_ledger AS existing
    WHERE existing.source_file_name = source_rows.source_file_name
      AND existing.source_row_number = source_rows.generated_source_row_number
);
GO

INSERT INTO raw.investment_income (
    source_investment_id,
    financial_year,
    period,
    transaction_date,
    posting_date,
    investment_account_code,
    investment_account_name_raw,
    income_category_raw,
    income_amount,
    fund_code,
    source_system,
    extract_date,
    reporting_period,
    source_file_name,
    source_sheet_name,
    source_row_number,
    load_status
)
SELECT
    source_investment_id,
    financial_year,
    period,
    CONVERT(NVARCHAR(50), transaction_date, 23),
    CONVERT(NVARCHAR(50), posting_date, 23),
    investment_account_code,
    investment_account_name_raw,
    income_category_raw,
    CAST(income_amount AS NVARCHAR(50)),
    fund_code,
    source_system,
    CONVERT(NVARCHAR(50), extract_date, 23),
    reporting_period,
    source_file_name,
    'Data',
    generated_source_row_number,
    'Loaded'
FROM (
    SELECT
        *,
        ROW_NUMBER() OVER (ORDER BY source_investment_id) AS generated_source_row_number
    FROM raw.src_investment_income
) AS source_rows
WHERE NOT EXISTS (
    SELECT 1
    FROM raw.investment_income AS existing
    WHERE existing.source_file_name = source_rows.source_file_name
      AND existing.source_row_number = source_rows.generated_source_row_number
);
GO

INSERT INTO raw.budget_extract (
    source_budget_id,
    financial_year,
    period,
    account_code,
    account_name_raw,
    cost_centre_code,
    agency_source_code,
    business_unit_source_code,
    fund_code,
    budget_amount,
    budget_version,
    source_system,
    extract_date,
    reporting_period,
    source_file_name,
    source_sheet_name,
    source_row_number,
    load_status
)
SELECT
    source_budget_id,
    financial_year,
    period,
    account_code,
    account_name_raw,
    cost_centre_code,
    agency_source_code,
    business_unit_source_code,
    fund_code,
    CAST(budget_amount AS NVARCHAR(50)),
    budget_version,
    source_system,
    CONVERT(NVARCHAR(50), extract_date, 23),
    reporting_period,
    source_file_name,
    'Data',
    generated_source_row_number,
    'Loaded'
FROM (
    SELECT
        *,
        ROW_NUMBER() OVER (ORDER BY source_budget_id) AS generated_source_row_number
    FROM raw.src_budget_extract
) AS source_rows
WHERE NOT EXISTS (
    SELECT 1
    FROM raw.budget_extract AS existing
    WHERE existing.source_file_name = source_rows.source_file_name
      AND existing.source_row_number = source_rows.generated_source_row_number
);
GO

INSERT INTO raw.claim_liability_valuation (
    source_valuation_id,
    valuation_date,
    financial_year,
    accident_year,
    claim_cohort,
    liability_component_raw,
    paid_claims_amount,
    paid_recoveries,
    opening_gross_outstanding_liability,
    opening_expected_recoveries,
    opening_net_outstanding_liability,
    gross_outstanding_liability,
    expected_recoveries,
    net_outstanding_liability,
    movement_net_outstanding_liability,
    discount_rate,
    inflation_rate,
    source_system,
    extract_date,
    reporting_period,
    source_file_name,
    source_sheet_name,
    source_row_number,
    load_status
)
SELECT
    source_valuation_id,
    CONVERT(NVARCHAR(50), valuation_date, 23),
    financial_year,
    CAST(accident_year AS NVARCHAR(50)),
    claim_cohort,
    liability_component_raw,

    CONVERT(NVARCHAR(50), TRY_CONVERT(DECIMAL(18, 2), paid_claims_amount)),
    CONVERT(NVARCHAR(50), TRY_CONVERT(DECIMAL(18, 2), paid_recoveries)),
    CONVERT(NVARCHAR(50), TRY_CONVERT(DECIMAL(18, 2), opening_gross_outstanding_liability)),
    CONVERT(NVARCHAR(50), TRY_CONVERT(DECIMAL(18, 2), opening_expected_recoveries)),
    CONVERT(NVARCHAR(50), TRY_CONVERT(DECIMAL(18, 2), opening_net_outstanding_liability)),
    CONVERT(NVARCHAR(50), TRY_CONVERT(DECIMAL(18, 2), gross_outstanding_liability)),
    CONVERT(NVARCHAR(50), TRY_CONVERT(DECIMAL(18, 2), expected_recoveries)),
    CONVERT(NVARCHAR(50), TRY_CONVERT(DECIMAL(18, 2), net_outstanding_liability)),
    CONVERT(NVARCHAR(50), TRY_CONVERT(DECIMAL(18, 2), movement_net_outstanding_liability)),
    CONVERT(NVARCHAR(50), TRY_CONVERT(DECIMAL(9, 4), discount_rate)),
    CONVERT(NVARCHAR(50), TRY_CONVERT(DECIMAL(9, 4), inflation_rate)),

    source_system,
    CONVERT(NVARCHAR(50), extract_date, 23),
    reporting_period,
    source_file_name,
    'Data',
    generated_source_row_number,
    'Loaded'
FROM (
    SELECT
        *,
        ROW_NUMBER() OVER (ORDER BY source_valuation_id) AS generated_source_row_number
    FROM raw.src_claim_liability_valuation
) AS source_rows
WHERE NOT EXISTS (
    SELECT 1
    FROM raw.claim_liability_valuation AS existing
    WHERE existing.source_file_name = source_rows.source_file_name
      AND existing.source_row_number = source_rows.generated_source_row_number
);
GO

SELECT 'raw.general_ledger' AS table_name, COUNT(*) AS row_count
FROM raw.general_ledger
UNION ALL
SELECT 'raw.investment_income', COUNT(*)
FROM raw.investment_income
UNION ALL
SELECT 'raw.budget_extract', COUNT(*)
FROM raw.budget_extract
UNION ALL
SELECT 'raw.claim_liability_valuation', COUNT(*)
FROM raw.claim_liability_valuation;
GO

IF OBJECT_ID('raw.src_general_ledger', 'SN') IS NOT NULL
    DROP SYNONYM raw.src_general_ledger;

IF OBJECT_ID('raw.src_investment_income', 'SN') IS NOT NULL
    DROP SYNONYM raw.src_investment_income;

IF OBJECT_ID('raw.src_budget_extract', 'SN') IS NOT NULL
    DROP SYNONYM raw.src_budget_extract;

IF OBJECT_ID('raw.src_claim_liability_valuation', 'SN') IS NOT NULL
    DROP SYNONYM raw.src_claim_liability_valuation;
GO
