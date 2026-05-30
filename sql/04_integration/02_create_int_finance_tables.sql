USE WorkersCompReporting;
GO

/*
    Conformed general ledger table.

    Purpose:
    - keeps one row per general ledger transaction;
    - uses generated SQL keys for agency and business unit;
    - maps account codes to annual-report-style statement lines;
    - creates a reporting-friendly statement amount;
    - flags unmapped or review accounts before curated financial reporting.

    Important:
    - net_amount is the accounting amount from staging.
    - statement_amount is adjusted for reporting display:
        debit-normal accounts keep their sign;
        credit-normal accounts are multiplied by -1 so income/recovery lines display as positive.
*/

IF OBJECT_ID('int.general_ledger_mapped', 'U') IS NOT NULL
    DROP TABLE int.general_ledger_mapped;
GO

CREATE TABLE int.general_ledger_mapped (
    ledger_key INT NOT NULL PRIMARY KEY,
    agency_key INT NULL,
    business_unit_key INT NULL,

    raw_record_id BIGINT NOT NULL,
    load_batch_id INT NULL,

    journal_id NVARCHAR(50) NULL,
    financial_year NVARCHAR(20) NULL,
    period NVARCHAR(20) NULL,
    posting_date DATE NULL,

    account_code NVARCHAR(50) NULL,
    account_name_raw NVARCHAR(250) NULL,
    cost_centre_code NVARCHAR(50) NULL,
    fund_code NVARCHAR(50) NULL,

    debit_amount DECIMAL(18, 2) NULL,
    credit_amount DECIMAL(18, 2) NULL,
    net_amount DECIMAL(18, 2) NULL,
    statement_amount DECIMAL(18, 2) NULL,

    statement_name NVARCHAR(100) NULL,
    statement_section NVARCHAR(100) NULL,
    statement_line NVARCHAR(250) NULL,
    normal_balance NVARCHAR(20) NULL,
    statement_display_order INT NULL,

    transaction_description NVARCHAR(500) NULL,

    account_mapping_review_required_flag BIT NOT NULL,
    classification_review_required_flag BIT NOT NULL,

    source_system NVARCHAR(200) NULL,
    extract_date DATE NULL,
    reporting_period NVARCHAR(20) NULL,
    source_file_name NVARCHAR(260) NULL,
    loaded_at DATETIME2(0) NULL
);
GO

INSERT INTO int.general_ledger_mapped (
    ledger_key,
    agency_key,
    business_unit_key,

    raw_record_id,
    load_batch_id,

    journal_id,
    financial_year,
    period,
    posting_date,

    account_code,
    account_name_raw,
    cost_centre_code,
    fund_code,

    debit_amount,
    credit_amount,
    net_amount,
    statement_amount,

    statement_name,
    statement_section,
    statement_line,
    normal_balance,
    statement_display_order,

    transaction_description,

    account_mapping_review_required_flag,
    classification_review_required_flag,

    source_system,
    extract_date,
    reporting_period,
    source_file_name,
    loaded_at
)
SELECT
    gl.ledger_key,
    gl.agency_key,
    gl.business_unit_key,

    gl.raw_record_id,
    gl.load_batch_id,

    gl.journal_id,
    gl.financial_year,
    gl.period,
    gl.posting_date,

    gl.account_code,
    gl.account_name_raw,
    gl.cost_centre_code,
    gl.fund_code,

    gl.debit_amount,
    gl.credit_amount,
    gl.net_amount,

    -- show the absolute reporting value 
    CASE
        WHEN fsl.normal_balance = 'Credit'
        THEN gl.net_amount * -1
        ELSE gl.net_amount
    END AS statement_amount,

    fsl.statement_name,
    fsl.statement_section,
    fsl.statement_line,
    fsl.normal_balance,
    fsl.display_order AS statement_display_order,

    gl.transaction_description,

    CASE
        WHEN fsl.financial_statement_line_map_id IS NULL
          OR fsl.statement_section = 'Unmapped or Review'
        THEN 1
        ELSE 0
    END AS account_mapping_review_required_flag,

    CASE
        WHEN fsl.financial_statement_line_map_id IS NULL
          OR fsl.statement_section = 'Unmapped or Review'
        THEN 1
        ELSE 0
    END AS classification_review_required_flag,

    gl.source_system,
    gl.extract_date,
    gl.reporting_period,
    gl.source_file_name,
    gl.loaded_at
FROM stg.general_ledger AS gl
LEFT JOIN map.financial_statement_line_map AS fsl
    ON fsl.source_domain = 'general_ledger_account'
   AND fsl.source_code = gl.account_code
   AND fsl.active_flag = 1
WHERE gl.ledger_key IS NOT NULL;
GO


/*
    Validate int.general_ledger_mapped.
*/

SELECT
    'int.general_ledger_mapped row count' AS check_name,
    COUNT(*) AS check_value
FROM int.general_ledger_mapped

UNION ALL

SELECT
    'stg.general_ledger row count with ledger_key',
    COUNT(*)
FROM stg.general_ledger
WHERE ledger_key IS NOT NULL

UNION ALL

SELECT
    'missing statement line mapping',
    COUNT(*)
FROM int.general_ledger_mapped
WHERE statement_line IS NULL

UNION ALL

SELECT
    'account mapping review required rows',
    COUNT(*)
FROM int.general_ledger_mapped
WHERE account_mapping_review_required_flag = 1

UNION ALL

SELECT
    'classification review required rows',
    COUNT(*)
FROM int.general_ledger_mapped
WHERE classification_review_required_flag = 1

UNION ALL

SELECT
    'missing agency key rows',
    COUNT(*)
FROM int.general_ledger_mapped
WHERE agency_key IS NULL

UNION ALL

SELECT
    'missing business unit key rows',
    COUNT(*)
FROM int.general_ledger_mapped
WHERE business_unit_key IS NULL;
GO

SELECT
    account_code,
    account_name_raw,
    statement_name,
    statement_section,
    statement_line,
    normal_balance,
    COUNT(*) AS ledger_row_count,
    SUM(debit_amount) AS debit_amount_total,
    SUM(credit_amount) AS credit_amount_total,
    SUM(net_amount) AS net_amount_total,
    SUM(statement_amount) AS statement_amount_total,
    MAX(CAST(classification_review_required_flag AS INT)) AS classification_review_required_flag
FROM int.general_ledger_mapped
GROUP BY
    account_code,
    account_name_raw,
    statement_name,
    statement_section,
    statement_line,
    normal_balance
ORDER BY
    MAX(statement_display_order),
    account_code;
GO


/*
    Conformed budget table.

    Purpose:
    - keeps one row per budget extract line;
    - maps budget account codes to the same financial statement lines as ledger actuals;
    - creates a statement_amount for annual-report-style budget comparison;
    - supports actual versus budget reconciliation by account, agency, and business unit.
*/

IF OBJECT_ID('int.budget_mapped', 'U') IS NOT NULL
    DROP TABLE int.budget_mapped;
GO

CREATE TABLE int.budget_mapped (
    budget_key INT NOT NULL PRIMARY KEY,
    agency_key INT NULL,
    business_unit_key INT NULL,

    raw_record_id BIGINT NOT NULL,
    load_batch_id INT NULL,

    financial_year NVARCHAR(20) NULL,
    period NVARCHAR(20) NULL,

    account_code NVARCHAR(50) NULL,
    account_name_raw NVARCHAR(250) NULL,

    budget_amount DECIMAL(18, 2) NULL,
    statement_budget_amount DECIMAL(18, 2) NULL,
    budget_version NVARCHAR(100) NULL,

    statement_name NVARCHAR(100) NULL,
    statement_section NVARCHAR(100) NULL,
    statement_line NVARCHAR(250) NULL,
    normal_balance NVARCHAR(20) NULL,
    statement_display_order INT NULL,

    account_mapping_review_required_flag BIT NOT NULL,
    classification_review_required_flag BIT NOT NULL,

    source_system NVARCHAR(200) NULL,
    extract_date DATE NULL,
    reporting_period NVARCHAR(20) NULL,
    source_file_name NVARCHAR(260) NULL,
    loaded_at DATETIME2(0) NULL
);
GO

INSERT INTO int.budget_mapped (
    budget_key,
    agency_key,
    business_unit_key,

    raw_record_id,
    load_batch_id,

    financial_year,
    period,

    account_code,
    account_name_raw,

    budget_amount,
    statement_budget_amount,
    budget_version,

    statement_name,
    statement_section,
    statement_line,
    normal_balance,
    statement_display_order,

    account_mapping_review_required_flag,
    classification_review_required_flag,

    source_system,
    extract_date,
    reporting_period,
    source_file_name,
    loaded_at
)
SELECT
    b.budget_key,
    b.agency_key,
    b.business_unit_key,

    b.raw_record_id,
    b.load_batch_id,

    b.financial_year,
    b.period,

    b.account_code,
    b.account_name_raw,

    b.budget_amount,

    CASE
        WHEN fsl.normal_balance = 'Credit'
        THEN b.budget_amount * -1
        ELSE b.budget_amount
    END AS statement_budget_amount,

    b.budget_version,

    fsl.statement_name,
    fsl.statement_section,
    fsl.statement_line,
    fsl.normal_balance,
    fsl.display_order AS statement_display_order,

    CASE
        WHEN fsl.financial_statement_line_map_id IS NULL
          OR fsl.statement_section = 'Unmapped or Review'
        THEN 1
        ELSE 0
    END AS account_mapping_review_required_flag,

    CASE
        WHEN fsl.financial_statement_line_map_id IS NULL
          OR fsl.statement_section = 'Unmapped or Review'
        THEN 1
        ELSE 0
    END AS classification_review_required_flag,

    b.source_system,
    b.extract_date,
    b.reporting_period,
    b.source_file_name,
    b.loaded_at
FROM stg.budget_extract AS b
LEFT JOIN map.financial_statement_line_map AS fsl
    ON fsl.source_domain = 'general_ledger_account'
   AND fsl.source_code = b.account_code
   AND fsl.active_flag = 1
WHERE b.budget_key IS NOT NULL;
GO

/*
    Validate int.budget_mapped.
*/

SELECT
    'int.budget_mapped row count' AS check_name,
    COUNT(*) AS check_value
FROM int.budget_mapped

UNION ALL

SELECT
    'stg.budget_extract row count with budget_key',
    COUNT(*)
FROM stg.budget_extract
WHERE budget_key IS NOT NULL

UNION ALL

SELECT
    'missing statement line mapping',
    COUNT(*)
FROM int.budget_mapped
WHERE statement_line IS NULL

UNION ALL

SELECT
    'account mapping review required rows',
    COUNT(*)
FROM int.budget_mapped
WHERE account_mapping_review_required_flag = 1

UNION ALL

SELECT
    'missing agency key rows',
    COUNT(*)
FROM int.budget_mapped
WHERE agency_key IS NULL

UNION ALL

SELECT
    'missing business unit key rows',
    COUNT(*)
FROM int.budget_mapped
WHERE business_unit_key IS NULL;
GO

SELECT
    account_code,
    account_name_raw,
    statement_name,
    statement_section,
    statement_line,
    normal_balance,
    COUNT(*) AS budget_row_count,
    SUM(budget_amount) AS budget_amount_total,
    SUM(statement_budget_amount) AS statement_budget_amount_total,
    MAX(CAST(classification_review_required_flag AS INT)) AS classification_review_required_flag
FROM int.budget_mapped
GROUP BY
    account_code,
    account_name_raw,
    statement_name,
    statement_section,
    statement_line,
    normal_balance
ORDER BY
    MAX(statement_display_order),
    account_code;
GO



/*
    Conformed investment income table.

    Purpose:
    - keeps one row per investment income transaction;
    - standardises investment income for financial reporting;
    - keeps fund and investment account details for reconciliation;
    - maps investment income into annual-report-style statement fields;
    - prepares investment income for annual-report-style income views.
*/

IF OBJECT_ID('int.investment_income_mapped', 'U') IS NOT NULL
    DROP TABLE int.investment_income_mapped;
GO

CREATE TABLE int.investment_income_mapped (
    investment_income_key INT NOT NULL PRIMARY KEY,

    raw_record_id BIGINT NOT NULL,
    load_batch_id INT NULL,

    financial_year NVARCHAR(20) NULL,
    period NVARCHAR(20) NULL,

    transaction_date DATE NULL,
    posting_date DATE NULL,
    posting_lag_days INT NULL,

    fund_code NVARCHAR(50) NULL,
    investment_account_code NVARCHAR(50) NULL,

    income_category_raw NVARCHAR(150) NULL,
    income_category_reporting NVARCHAR(150) NULL,
    income_group NVARCHAR(150) NULL,

    income_amount DECIMAL(18, 2) NULL,
    statement_income_amount DECIMAL(18, 2) NULL,

    statement_name NVARCHAR(100) NULL,
    statement_section NVARCHAR(100) NULL,
    statement_line NVARCHAR(250) NULL,
    normal_balance NVARCHAR(20) NULL,
    statement_display_order INT NULL,

    income_mapping_review_required_flag BIT NOT NULL,
    classification_review_required_flag BIT NOT NULL,

    source_system NVARCHAR(200) NULL,
    extract_date DATE NULL,
    reporting_period NVARCHAR(20) NULL,
    source_file_name NVARCHAR(260) NULL,
    loaded_at DATETIME2(0) NULL
);
GO

INSERT INTO int.investment_income_mapped (
    investment_income_key,

    raw_record_id,
    load_batch_id,

    financial_year,
    period,

    transaction_date,
    posting_date,
    posting_lag_days,

    fund_code,
    investment_account_code,

    income_category_raw,
    income_category_reporting,
    income_group,

    income_amount,
    statement_income_amount,

    statement_name,
    statement_section,
    statement_line,
    normal_balance,
    statement_display_order,

    income_mapping_review_required_flag,
    classification_review_required_flag,

    source_system,
    extract_date,
    reporting_period,
    source_file_name,
    loaded_at
)
SELECT
    ii.investment_income_key,

    ii.raw_record_id,
    ii.load_batch_id,

    ii.financial_year,
    ii.period,

    ii.transaction_date,
    ii.posting_date,
    DATEDIFF(DAY, ii.transaction_date, ii.posting_date) AS posting_lag_days,

    ii.fund_code,
    ii.investment_account_code,

    ii.income_category_raw,
    ii.income_category_raw AS income_category_reporting,
    'Investment Income' AS income_group,

    ii.income_amount,
    ii.income_amount AS statement_income_amount,

    fsl.statement_name,
    fsl.statement_section,
    fsl.statement_line,
    fsl.normal_balance,
    fsl.display_order AS statement_display_order,

    CASE
        WHEN fsl.financial_statement_line_map_id IS NULL
          OR fsl.statement_section = 'Unmapped or Review'
        THEN 1
        ELSE 0
    END AS income_mapping_review_required_flag,

    CASE
        WHEN fsl.financial_statement_line_map_id IS NULL
          OR fsl.statement_section = 'Unmapped or Review'
        THEN 1
        ELSE 0
    END AS classification_review_required_flag,

    ii.source_system,
    ii.extract_date,
    ii.reporting_period,
    ii.source_file_name,
    ii.loaded_at
FROM stg.investment_income AS ii
LEFT JOIN map.financial_statement_line_map AS fsl
    ON fsl.source_domain = 'investment_income_account'
   AND fsl.source_code = ii.investment_account_code
   AND fsl.active_flag = 1
WHERE ii.investment_income_key IS NOT NULL;
GO


/*
    Validate int.investment_income_mapped.
*/

SELECT
    'int.investment_income_mapped row count' AS check_name,
    COUNT(*) AS check_value
FROM int.investment_income_mapped

UNION ALL

SELECT
    'stg.investment_income row count with investment_income_key',
    COUNT(*)
FROM stg.investment_income
WHERE investment_income_key IS NOT NULL

UNION ALL

SELECT
    'missing fund code rows',
    COUNT(*)
FROM int.investment_income_mapped
WHERE fund_code IS NULL

UNION ALL

SELECT
    'missing statement line mapping',
    COUNT(*)
FROM int.investment_income_mapped
WHERE statement_line IS NULL

UNION ALL

SELECT
    'income mapping review required rows',
    COUNT(*)
FROM int.investment_income_mapped
WHERE income_mapping_review_required_flag = 1

UNION ALL

SELECT
    'posting before transaction rows',
    COUNT(*)
FROM int.investment_income_mapped
WHERE posting_date < transaction_date
GO

SELECT
    income_category_reporting,
    income_group,
    statement_name,
    statement_section,
    statement_line,
    COUNT(*) AS income_row_count,
    SUM(income_amount) AS income_amount_total,
    SUM(statement_income_amount) AS statement_income_amount_total,
    MAX(CAST(classification_review_required_flag AS INT)) AS classification_review_required_flag
FROM int.investment_income_mapped
GROUP BY
    income_category_reporting,
    income_group,
    statement_name,
    statement_section,
    statement_line
ORDER BY
    income_category_reporting;
GO



/*
    Conformed claim liability valuation table.

    Purpose:
    - keeps one row per valuation cohort and liability component;
    - supports actuarial-support reconciliation, not certified actuarial valuation;
    - separates paid claims, opening liability, closing liability, and liability movement;
    - prepares outstanding claims liability notes for the Excel financial pack.

    Important:
    - closing_* fields represent the liability position at valuation date.
    - opening_* fields represent the comparative/opening liability position.
    - movement_* fields represent closing minus opening liability movement.
*/

IF OBJECT_ID('int.claim_liability_valuation', 'U') IS NOT NULL
    DROP TABLE int.claim_liability_valuation;
GO

CREATE TABLE int.claim_liability_valuation (
    valuation_key INT NOT NULL PRIMARY KEY,

    raw_record_id BIGINT NOT NULL,
    load_batch_id INT NULL,

    valuation_date DATE NULL,
    financial_year NVARCHAR(20) NULL,
    valuation_basis NVARCHAR(150) NULL,

    accident_year INT NULL,
    development_year INT NULL,
    claim_cohort NVARCHAR(200) NULL,
    liability_component_raw NVARCHAR(150) NULL,
    liability_component_reporting NVARCHAR(150) NULL,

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

    calculated_opening_net_outstanding_liability DECIMAL(18, 2) NULL,
    calculated_closing_net_outstanding_liability DECIMAL(18, 2) NULL,
    calculated_movement_net_outstanding_liability DECIMAL(18, 2) NULL,

    opening_net_liability_variance DECIMAL(18, 2) NULL,
    closing_net_liability_variance DECIMAL(18, 2) NULL,
    movement_net_liability_variance DECIMAL(18, 2) NULL,

    actuarial_support_caveat NVARCHAR(300) NOT NULL,

    source_system NVARCHAR(200) NULL,
    extract_date DATE NULL,
    reporting_period NVARCHAR(20) NULL,
    source_file_name NVARCHAR(260) NULL,
    loaded_at DATETIME2(0) NULL
);
GO

INSERT INTO int.claim_liability_valuation (
    valuation_key,

    raw_record_id,
    load_batch_id,

    valuation_date,
    financial_year,
    valuation_basis,

    accident_year,
    development_year,
    claim_cohort,
    liability_component_raw,
    liability_component_reporting,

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

    calculated_opening_net_outstanding_liability,
    calculated_closing_net_outstanding_liability,
    calculated_movement_net_outstanding_liability,

    opening_net_liability_variance,
    closing_net_liability_variance,
    movement_net_liability_variance,

    actuarial_support_caveat,

    source_system,
    extract_date,
    reporting_period,
    source_file_name,
    loaded_at
)
SELECT
    v.valuation_key,

    v.raw_record_id,
    v.load_batch_id,

    v.valuation_date,
    v.financial_year,
    v.valuation_basis,

    v.accident_year,
    v.development_year,
    v.claim_cohort,
    v.liability_component_raw,
    v.liability_component_raw AS liability_component_reporting,

    v.paid_claims_amount,

    v.opening_gross_outstanding_liability,
    v.opening_expected_recoveries,
    v.opening_net_outstanding_liability,

    v.closing_gross_outstanding_liability,
    v.closing_expected_recoveries,
    v.closing_net_outstanding_liability,

    v.movement_gross_outstanding_liability,
    v.movement_expected_recoveries,
    v.movement_net_outstanding_liability,

    v.opening_gross_outstanding_liability - v.opening_expected_recoveries
        AS calculated_opening_net_outstanding_liability,

    v.closing_gross_outstanding_liability - v.closing_expected_recoveries
        AS calculated_closing_net_outstanding_liability,

    (v.closing_gross_outstanding_liability - v.closing_expected_recoveries)
        - (v.opening_gross_outstanding_liability - v.opening_expected_recoveries)
        AS calculated_movement_net_outstanding_liability,

    v.opening_net_outstanding_liability
        - (v.opening_gross_outstanding_liability - v.opening_expected_recoveries)
        AS opening_net_liability_variance,

    v.closing_net_outstanding_liability
        - (v.closing_gross_outstanding_liability - v.closing_expected_recoveries)
        AS closing_net_liability_variance,

    v.movement_net_outstanding_liability
        - (
            (v.closing_gross_outstanding_liability - v.closing_expected_recoveries)
            - (v.opening_gross_outstanding_liability - v.opening_expected_recoveries)
          )
        AS movement_net_liability_variance,

    'Actuarial-support extract only. Not a certified actuarial valuation.'
        AS actuarial_support_caveat,

    v.source_system,
    v.extract_date,
    v.reporting_period,
    v.source_file_name,
    v.loaded_at
FROM stg.claim_liability_valuation AS v
WHERE v.valuation_key IS NOT NULL;
GO



/*
    Validate int.claim_liability_valuation.
*/

SELECT
    'int.claim_liability_valuation row count' AS check_name,
    COUNT(*) AS check_value
FROM int.claim_liability_valuation

UNION ALL

SELECT
    'stg.claim_liability_valuation row count with valuation_key',
    COUNT(*)
FROM stg.claim_liability_valuation
WHERE valuation_key IS NOT NULL

UNION ALL

SELECT
    'opening net liability variance rows',
    COUNT(*)
FROM int.claim_liability_valuation
WHERE ABS(opening_net_liability_variance) > 1

UNION ALL

SELECT
    'closing net liability variance rows',
    COUNT(*)
FROM int.claim_liability_valuation
WHERE ABS(closing_net_liability_variance) > 1

UNION ALL

SELECT
    'movement net liability variance rows',
    COUNT(*)
FROM int.claim_liability_valuation
WHERE ABS(movement_net_liability_variance) > 1

UNION ALL

SELECT
    'negative closing net outstanding liability rows',
    COUNT(*)
FROM int.claim_liability_valuation
WHERE closing_net_outstanding_liability < 0

UNION ALL

SELECT
    'negative paid claims amount rows',
    COUNT(*)
FROM int.claim_liability_valuation
WHERE paid_claims_amount < 0;
GO

SELECT
    liability_component_reporting,
    COUNT(*) AS valuation_row_count,
    SUM(paid_claims_amount) AS paid_claims_amount_total,
    SUM(opening_net_outstanding_liability) AS opening_net_outstanding_liability_total,
    SUM(closing_net_outstanding_liability) AS closing_net_outstanding_liability_total,
    SUM(movement_net_outstanding_liability) AS movement_net_outstanding_liability_total
FROM int.claim_liability_valuation
GROUP BY
    liability_component_reporting
ORDER BY
    liability_component_reporting;
GO

SELECT
    accident_year,
    development_year,
    COUNT(*) AS valuation_row_count,
    SUM(paid_claims_amount) AS paid_claims_amount_total,
    SUM(closing_net_outstanding_liability) AS closing_net_outstanding_liability_total
FROM int.claim_liability_valuation
GROUP BY
    accident_year,
    development_year
ORDER BY
    accident_year,
    development_year;
GO


SELECT
    MAX(ABS(opening_net_liability_variance)) AS max_opening_net_liability_variance,
    MAX(ABS(closing_net_liability_variance)) AS max_closing_net_liability_variance,
    MAX(ABS(movement_net_liability_variance)) AS max_movement_net_liability_variance
FROM int.claim_liability_valuation;
GO



/*
    finance integration summary.

    Purpose:
    - confirms the finance conformed tables have been created;
    - summarizes finance rows requiring review;
    - captures key totals for reconciliation and annual-report-style outputs.
*/

SELECT
    table_name,
    row_count
FROM (
    SELECT 'int.general_ledger_mapped' AS table_name, COUNT(*) AS row_count
    FROM int.general_ledger_mapped

    UNION ALL

    SELECT 'int.budget_mapped', COUNT(*)
    FROM int.budget_mapped

    UNION ALL

    SELECT 'int.investment_income_mapped', COUNT(*)
    FROM int.investment_income_mapped

    UNION ALL

    SELECT 'int.claim_liability_valuation', COUNT(*)
    FROM int.claim_liability_valuation
) AS row_counts
ORDER BY
    table_name;
GO

SELECT
    review_area,
    review_count
FROM (
    SELECT
        'General ledger account mapping review required' AS review_area,
        COUNT(*) AS review_count
    FROM int.general_ledger_mapped
    WHERE classification_review_required_flag = 1

    UNION ALL

    SELECT
        'Budget account mapping review required',
        COUNT(*)
    FROM int.budget_mapped
    WHERE classification_review_required_flag = 1

    UNION ALL

    SELECT
        'Investment income mapping review required',
        COUNT(*)
    FROM int.investment_income_mapped
    WHERE classification_review_required_flag = 1

    UNION ALL

    SELECT
        'Valuation opening variance over $1 tolerance',
        COUNT(*)
    FROM int.claim_liability_valuation
    WHERE ABS(opening_net_liability_variance) > 1.00

    UNION ALL

    SELECT
        'Valuation closing variance over $1 tolerance',
        COUNT(*)
    FROM int.claim_liability_valuation
    WHERE ABS(closing_net_liability_variance) > 1.00

    UNION ALL

    SELECT
        'Valuation movement variance over $1 tolerance',
        COUNT(*)
    FROM int.claim_liability_valuation
    WHERE ABS(movement_net_liability_variance) > 1.00
) AS review_summary
ORDER BY
    review_area;
GO

SELECT
    statement_name,
    statement_section,
    statement_line,
    COUNT(*) AS ledger_row_count,
    SUM(net_amount) AS net_amount_total,
    SUM(statement_amount) AS statement_amount_total
FROM int.general_ledger_mapped
GROUP BY
    statement_name,
    statement_section,
    statement_line,
    statement_display_order
ORDER BY
    statement_display_order,
    statement_line;
GO

SELECT
    'Claim payment net amount' AS total_name,
    SUM(net_payment_amount) AS total_amount
FROM int.claim_payments

UNION ALL

SELECT
    'Ledger claims expense net amount',
    SUM(net_amount)
FROM int.general_ledger_mapped
WHERE statement_line = 'Claims Expense'

UNION ALL

SELECT
    'Valuation paid claims amount',
    SUM(paid_claims_amount)
FROM int.claim_liability_valuation

UNION ALL

SELECT
    'Valuation closing net outstanding liability',
    SUM(closing_net_outstanding_liability)
FROM int.claim_liability_valuation

UNION ALL

SELECT
    'Valuation movement net outstanding liability',
    SUM(movement_net_outstanding_liability)
FROM int.claim_liability_valuation

UNION ALL

SELECT
    'Investment income amount',
    SUM(statement_income_amount)
FROM int.investment_income_mapped;
GO
