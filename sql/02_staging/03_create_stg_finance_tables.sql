USE WorkersCompReporting;
GO

/*
    Staging finance, budget, investment income, and valuation tables.

    Purpose:
    - convert raw finance extracts into typed SQL fields;
    - attach SQL-created entity keys from map.*_key_map tables;
    - preserve raw identifiers and source values for reconciliation;
    - prepare financial data for ledger reconciliation, budget analysis,
      liability movement analysis, and annual-report-style outputs.
*/

IF OBJECT_ID('stg.general_ledger', 'U') IS NOT NULL
    DROP TABLE stg.general_ledger;
GO

CREATE TABLE stg.general_ledger (
    ledger_key INT NULL,
    agency_key INT NULL,
    business_unit_key INT NULL,

    raw_record_id BIGINT NOT NULL,
    load_batch_id INT NULL,

    source_gl_id NVARCHAR(50) NULL,
    journal_id NVARCHAR(50) NULL,
    financial_year NVARCHAR(20) NULL,

    account_code NVARCHAR(50) NULL,
    account_name_raw NVARCHAR(250) NULL,
    cost_centre_code NVARCHAR(50) NULL,
    fund_code NVARCHAR(50) NULL,

    posting_date DATE NULL,
    period NVARCHAR(20) NULL,

    debit_amount DECIMAL(18, 2) NULL,
    credit_amount DECIMAL(18, 2) NULL,
    net_amount DECIMAL(18, 2) NULL,

    transaction_description NVARCHAR(500) NULL,

    source_system NVARCHAR(200) NULL,
    extract_date DATE NULL,
    reporting_period NVARCHAR(20) NULL,
    source_file_name NVARCHAR(260) NULL,
    loaded_at DATETIME2(0) NULL
);
GO

IF OBJECT_ID('stg.investment_income', 'U') IS NOT NULL
    DROP TABLE stg.investment_income;
GO

CREATE TABLE stg.investment_income (
    investment_income_key INT NULL,

    raw_record_id BIGINT NOT NULL,
    load_batch_id INT NULL,

    source_investment_id NVARCHAR(50) NULL,
    financial_year NVARCHAR(20) NULL,
    period NVARCHAR(20) NULL,

    transaction_date DATE NULL,
    posting_date DATE NULL,

    fund_code NVARCHAR(50) NULL,
    investment_account_code NVARCHAR(50) NULL,
    income_category_raw NVARCHAR(150) NULL,

    income_amount DECIMAL(18, 2) NULL,

    source_system NVARCHAR(200) NULL,
    extract_date DATE NULL,
    reporting_period NVARCHAR(20) NULL,
    source_file_name NVARCHAR(260) NULL,
    loaded_at DATETIME2(0) NULL
);
GO


IF OBJECT_ID('stg.budget_extract', 'U') IS NOT NULL
    DROP TABLE stg.budget_extract;
GO

CREATE TABLE stg.budget_extract (
    budget_key INT NULL,
    agency_key INT NULL,
    business_unit_key INT NULL,

    raw_record_id BIGINT NOT NULL,
    load_batch_id INT NULL,

    source_budget_id NVARCHAR(50) NULL,
    financial_year NVARCHAR(20) NULL,
    period NVARCHAR(20) NULL,

    account_code NVARCHAR(50) NULL,
    account_name_raw NVARCHAR(250) NULL,

    agency_source_code NVARCHAR(50) NULL,
    business_unit_source_code NVARCHAR(50) NULL,

    budget_amount DECIMAL(18, 2) NULL,
    budget_version NVARCHAR(100) NULL,

    source_system NVARCHAR(200) NULL,
    extract_date DATE NULL,
    reporting_period NVARCHAR(20) NULL,
    source_file_name NVARCHAR(260) NULL,
    loaded_at DATETIME2(0) NULL
);
GO

IF OBJECT_ID('stg.claim_liability_valuation', 'U') IS NOT NULL
    DROP TABLE stg.claim_liability_valuation;
GO

CREATE TABLE stg.claim_liability_valuation (
    valuation_key INT NULL,

    raw_record_id BIGINT NOT NULL,
    load_batch_id INT NULL,

    source_valuation_id NVARCHAR(50) NULL,
    valuation_date DATE NULL,
    financial_year NVARCHAR(20) NULL,
    valuation_basis NVARCHAR(150) NULL,

    accident_year INT NULL,
    development_year INT NULL,
    claim_cohort NVARCHAR(200) NULL,
    liability_component_raw NVARCHAR(150) NULL,

    paid_claims_amount DECIMAL(18, 2) NULL,

    opening_gross_outstanding_liability DECIMAL(18, 2) NULL,
    opening_expected_recoveries DECIMAL(18, 2) NULL,
    opening_net_outstanding_liability DECIMAL(18, 2) NULL,

    closing_gross_outstanding_liability DECIMAL(18, 2) NULL,
    closing_expected_recoveries DECIMAL(18, 2) NULL,
    closing_net_outstanding_liability DECIMAL(18, 2) NULL,

    movement_gross_outstanding_liability DECIMAL(18, 2) NULL,
    movement_expected_recoveries DECIMAL(18, 2) NULL,
    movement_net_outstanding_liability DECIMAL(18, 2) NULL,

    source_system NVARCHAR(200) NULL,
    extract_date DATE NULL,
    reporting_period NVARCHAR(20) NULL,
    source_file_name NVARCHAR(260) NULL,
    loaded_at DATETIME2(0) NULL
);
GO


DECLARE @reporting_period NVARCHAR(20) = '2025-06';
DECLARE @extract_date DATE = '2025-07-03';
DECLARE @batch_name NVARCHAR(200) = CONCAT(@reporting_period, ' raw extract load');
DECLARE @load_batch_id INT;

SELECT @load_batch_id = MAX(load_batch_id)
FROM dq.load_batch
WHERE batch_name = @batch_name;

IF @load_batch_id IS NULL
BEGIN
    THROW 50001, 'No load batch found for the selected reporting period. Run sql/00_admin/02_assign_raw_load_batch.sql first.', 1;
END;


INSERT INTO stg.general_ledger (
    ledger_key,
    agency_key,
    business_unit_key,

    raw_record_id,
    load_batch_id,

    source_gl_id,
    journal_id,
    financial_year,

    account_code,
    account_name_raw,
    cost_centre_code,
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
    loaded_at
)
SELECT
    lkm.ledger_key,
    ak.agency_key,
    buk.business_unit_key,

    r.raw_record_id,
    r.load_batch_id,

    r.source_gl_id,
    r.journal_id,
    r.financial_year,

    r.account_code,
    r.account_name_raw,
    r.cost_centre_code,
    r.fund_code,

    TRY_CONVERT(DATE, r.posting_date) AS posting_date,
    r.period,

    TRY_CONVERT(DECIMAL(18, 2), r.debit_amount) AS debit_amount,
    TRY_CONVERT(DECIMAL(18, 2), r.credit_amount) AS credit_amount,
    TRY_CONVERT(DECIMAL(18, 2), r.net_amount) AS net_amount,

    r.transaction_description,

    r.source_system,
    TRY_CONVERT(DATE, r.extract_date) AS extract_date,
    r.reporting_period,
    r.source_file_name,
    r.loaded_at
FROM raw.general_ledger AS r
LEFT JOIN map.ledger_key_map AS lkm
    ON r.source_gl_id = lkm.source_gl_id
LEFT JOIN map.agency_key_map AS ak
    ON r.agency_source_code = ak.agency_source_code
LEFT JOIN map.business_unit_key_map AS buk
    ON r.agency_source_code = buk.agency_source_code
   AND r.business_unit_source_code = buk.business_unit_source_code
WHERE r.load_batch_id = @load_batch_id;



INSERT INTO stg.investment_income (
    investment_income_key,

    raw_record_id,
    load_batch_id,

    source_investment_id,
    financial_year,
    period,

    transaction_date,
    posting_date,

    fund_code,
    investment_account_code,
    income_category_raw,

    income_amount,

    source_system,
    extract_date,
    reporting_period,
    source_file_name,
    loaded_at
)
SELECT
    ikm.investment_income_key,

    r.raw_record_id,
    r.load_batch_id,

    r.source_investment_id,
    r.financial_year,
    r.period,

    TRY_CONVERT(DATE, r.transaction_date) AS transaction_date,
    TRY_CONVERT(DATE, r.posting_date) AS posting_date,

    r.fund_code,
    r.investment_account_code,
    r.income_category_raw,

    TRY_CONVERT(DECIMAL(18, 2), r.income_amount) AS income_amount,

    r.source_system,
    TRY_CONVERT(DATE, r.extract_date) AS extract_date,
    r.reporting_period,
    r.source_file_name,
    r.loaded_at
FROM raw.investment_income AS r
LEFT JOIN map.investment_income_key_map AS ikm
    ON r.source_investment_id = ikm.source_investment_id
WHERE r.load_batch_id = @load_batch_id;



INSERT INTO stg.budget_extract (
    budget_key,
    agency_key,
    business_unit_key,

    raw_record_id,
    load_batch_id,

    source_budget_id,
    financial_year,
    period,

    account_code,
    account_name_raw,

    agency_source_code,
    business_unit_source_code,

    budget_amount,
    budget_version,

    source_system,
    extract_date,
    reporting_period,
    source_file_name,
    loaded_at
)
SELECT
    bkm.budget_key,
    ak.agency_key,
    buk.business_unit_key,

    r.raw_record_id,
    r.load_batch_id,

    r.source_budget_id,
    r.financial_year,
    r.period,

    r.account_code,
    r.account_name_raw,

    r.agency_source_code,
    r.business_unit_source_code,

    TRY_CONVERT(DECIMAL(18, 2), r.budget_amount) AS budget_amount,
    r.budget_version,

    r.source_system,
    TRY_CONVERT(DATE, r.extract_date) AS extract_date,
    r.reporting_period,
    r.source_file_name,
    r.loaded_at
FROM raw.budget_extract AS r
LEFT JOIN map.budget_key_map AS bkm
    ON r.source_budget_id = bkm.source_budget_id
LEFT JOIN map.agency_key_map AS ak
    ON r.agency_source_code = ak.agency_source_code
LEFT JOIN map.business_unit_key_map AS buk
    ON r.agency_source_code = buk.agency_source_code
   AND r.business_unit_source_code = buk.business_unit_source_code
WHERE r.load_batch_id = @load_batch_id;



INSERT INTO stg.claim_liability_valuation (
    valuation_key,
    raw_record_id,
    load_batch_id,
    source_valuation_id,
    valuation_date,
    financial_year,
    valuation_basis,
    accident_year,
    development_year,
    claim_cohort,
    liability_component_raw,
    paid_claims_amount,
    opening_gross_outstanding_liability,
    opening_expected_recoveries,
    opening_net_outstanding_liability,
    closing_gross_outstanding_liability,
    closing_expected_recoveries,
    closing_net_outstanding_liability,
    movement_gross_outstanding_liability,
    movement_expected_recoveries,
    movement_net_outstanding_liability,
    source_system,
    extract_date,
    reporting_period,
    source_file_name,
    loaded_at
)
SELECT
    vkm.valuation_key,
    r.raw_record_id,
    r.load_batch_id,
    r.source_valuation_id,
    TRY_CONVERT(DATE, r.valuation_date),
    r.financial_year,
    'Synthetic actuarial-support valuation extract',
    TRY_CONVERT(INT, r.accident_year),
    YEAR(TRY_CONVERT(DATE, r.valuation_date)) - TRY_CONVERT(INT, r.accident_year),
    CONCAT(r.accident_year, ' - ', r.liability_component_raw),
    r.liability_component_raw,
    TRY_CONVERT(DECIMAL(18, 2), r.paid_claims_amount),
    TRY_CONVERT(DECIMAL(18, 2), r.opening_gross_outstanding_liability),
    TRY_CONVERT(DECIMAL(18, 2), r.opening_expected_recoveries),
    TRY_CONVERT(DECIMAL(18, 2), r.opening_net_outstanding_liability),
    TRY_CONVERT(DECIMAL(18, 2), r.gross_outstanding_liability),
    TRY_CONVERT(DECIMAL(18, 2), r.expected_recoveries),
    TRY_CONVERT(DECIMAL(18, 2), r.net_outstanding_liability),
    TRY_CONVERT(DECIMAL(18, 2), r.gross_outstanding_liability)
        - TRY_CONVERT(DECIMAL(18, 2), r.opening_gross_outstanding_liability),
    TRY_CONVERT(DECIMAL(18, 2), r.expected_recoveries)
        - TRY_CONVERT(DECIMAL(18, 2), r.opening_expected_recoveries),
    TRY_CONVERT(DECIMAL(18, 2), r.movement_net_outstanding_liability),
    r.source_system,
    TRY_CONVERT(DATE, r.extract_date),
    r.reporting_period,
    r.source_file_name,
    r.loaded_at
FROM raw.claim_liability_valuation AS r
LEFT JOIN map.valuation_key_map AS vkm
    ON r.source_valuation_id = vkm.source_valuation_id
WHERE r.load_batch_id = @load_batch_id;
GO




SELECT 'stg.general_ledger' AS table_name, COUNT(*) AS row_count
FROM stg.general_ledger
UNION ALL
SELECT 'stg.investment_income', COUNT(*)
FROM stg.investment_income
UNION ALL
SELECT 'stg.budget_extract', COUNT(*)
FROM stg.budget_extract
UNION ALL
SELECT 'stg.claim_liability_valuation', COUNT(*)
FROM stg.claim_liability_valuation;
GO

SELECT
    'stg.general_ledger missing ledger_key' AS check_name,
    COUNT(*) AS issue_count
FROM stg.general_ledger
WHERE ledger_key IS NULL
UNION ALL
SELECT
    'stg.general_ledger missing agency_key',
    COUNT(*)
FROM stg.general_ledger
WHERE agency_key IS NULL
UNION ALL
SELECT
    'stg.general_ledger missing business_unit_key',
    COUNT(*)
FROM stg.general_ledger
WHERE business_unit_key IS NULL
UNION ALL
SELECT
    'stg.investment_income missing investment_income_key',
    COUNT(*)
FROM stg.investment_income
WHERE investment_income_key IS NULL
UNION ALL
SELECT
    'stg.budget_extract missing budget_key',
    COUNT(*)
FROM stg.budget_extract
WHERE budget_key IS NULL
UNION ALL
SELECT
    'stg.budget_extract missing agency_key',
    COUNT(*)
FROM stg.budget_extract
WHERE agency_key IS NULL
UNION ALL
SELECT
    'stg.budget_extract missing business_unit_key',
    COUNT(*)
FROM stg.budget_extract
WHERE business_unit_key IS NULL
UNION ALL
SELECT
    'stg.claim_liability_valuation missing valuation_key',
    COUNT(*)
FROM stg.claim_liability_valuation
WHERE valuation_key IS NULL;
GO

SELECT
    account_code,
    account_name_raw,
    COUNT(*) AS row_count,
    SUM(debit_amount) AS debit_amount,
    SUM(credit_amount) AS credit_amount,
    SUM(net_amount) AS net_amount
FROM stg.general_ledger
GROUP BY
    account_code,
    account_name_raw
ORDER BY
    account_code;
GO

SELECT
    liability_component_raw,
    SUM(paid_claims_amount) AS paid_claims_amount,
    SUM(opening_net_outstanding_liability) AS opening_net_outstanding_liability,
    SUM(closing_net_outstanding_liability) AS closing_net_outstanding_liability,
    SUM(movement_net_outstanding_liability) AS movement_net_outstanding_liability
FROM stg.claim_liability_valuation
GROUP BY
    liability_component_raw
ORDER BY
    liability_component_raw;
GO
