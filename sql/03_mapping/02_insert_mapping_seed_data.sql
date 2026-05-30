USE WorkersCompReporting;
GO

/*
    Controlled mapping seed data.

    Purpose:
    - map source codes and raw classifications into controlled reporting groups;
    - support conformed tables, reconciliation, financial statement views,
      Power BI, Excel reporting, and FOI-style controlled outputs.

    This script should be rerunnable. Mapping rows are inserted only when the
    source domain and source code do not already exist.
*/

IF OBJECT_ID('map.financial_statement_line_map', 'U') IS NULL
BEGIN
    CREATE TABLE map.financial_statement_line_map (
        financial_statement_line_map_id INT IDENTITY(1,1) NOT NULL PRIMARY KEY,
        source_domain NVARCHAR(100) NOT NULL,
        source_code NVARCHAR(50) NOT NULL,
        source_description NVARCHAR(250) NULL,
        statement_name NVARCHAR(100) NOT NULL,
        statement_section NVARCHAR(100) NOT NULL,
        statement_line NVARCHAR(250) NOT NULL,
        normal_balance NVARCHAR(20) NULL,
        display_order INT NOT NULL,
        active_flag BIT NOT NULL DEFAULT 1,
        created_at DATETIME2(0) NOT NULL DEFAULT SYSUTCDATETIME()
    );
END;
GO

INSERT INTO map.financial_statement_line_map (
    source_domain,
    source_code,
    source_description,
    statement_name,
    statement_section,
    statement_line,
    normal_balance,
    display_order
)
SELECT *
FROM (
    VALUES
    ('general_ledger_account', '110300', 'Net GST Receivable', 'Assets and Liabilities', 'Current Receivables', 'Net GST Receivable', 'Debit', 110),
    ('general_ledger_account', '420200', 'Claims Related Recoveries', 'Income and Expenses', 'Income', 'Claims Related Recoveries', 'Credit', 210),
    ('general_ledger_account', '500100', 'Claims Expense', 'Income and Expenses', 'Expenses', 'Claims Expense', 'Debit', 310),
    ('general_ledger_account', '510100', 'Claims Administration Expense', 'Income and Expenses', 'Expenses', 'Claims Administration Expense', 'Debit', 320),
    ('general_ledger_account', '510200', 'Injury Management Expense', 'Income and Expenses', 'Expenses', 'Injury Management Expense', 'Debit', 330),
    ('general_ledger_account', '510300', 'Actuarial and Professional Services', 'Income and Expenses', 'Expenses', 'Actuarial and Professional Services', 'Debit', 340),
    ('general_ledger_account', '599999', 'Legacy suspense claims account', 'Income and Expenses', 'Unmapped or Review', 'Legacy Suspense Claims Account', 'Debit', 990),
    ('investment_income_account', '430100', 'Bank Interest Income', 'Income and Expenses', 'Income', 'Investment Income', 'Credit', 205),
    ('investment_income_account', '430200', 'Investment Interest Income', 'Income and Expenses', 'Income', 'Investment Income', 'Credit', 205),
    ('investment_income_account', '430300', 'Distribution Income', 'Income and Expenses', 'Income', 'Investment Income', 'Credit', 205)
) AS seed (
    source_domain,
    source_code,
    source_description,
    statement_name,
    statement_section,
    statement_line,
    normal_balance,
    display_order
)
WHERE NOT EXISTS (
    SELECT 1
    FROM map.financial_statement_line_map AS existing
    WHERE existing.source_domain = seed.source_domain
      AND existing.source_code = seed.source_code
);
GO

SELECT
    source_domain,
    source_code,
    source_description,
    statement_name,
    statement_section,
    statement_line,
    normal_balance,
    display_order,
    active_flag
FROM map.financial_statement_line_map
ORDER BY
    display_order,
    source_code;
GO


/*
    Payment category mapping.

    Maps raw claim payment categories into controlled reporting groups.
    This supports claims expense notes, Power BI financial analysis,
    and high-cost claim trend analysis.
*/

IF OBJECT_ID('map.payment_category_map', 'U') IS NULL
BEGIN
    CREATE TABLE map.payment_category_map (
        payment_category_map_id INT IDENTITY(1,1) NOT NULL PRIMARY KEY,
        source_domain NVARCHAR(100) NOT NULL,
        source_payment_category NVARCHAR(100) NOT NULL,
        reporting_payment_category NVARCHAR(100) NOT NULL,
        payment_category_group NVARCHAR(100) NOT NULL,
        claims_expense_note_line NVARCHAR(150) NOT NULL,
        include_in_claim_cost_flag BIT NOT NULL DEFAULT 1,
        review_required_flag BIT NOT NULL DEFAULT 0,
        display_order INT NOT NULL,
        active_flag BIT NOT NULL DEFAULT 1,
        created_at DATETIME2(0) NOT NULL DEFAULT SYSUTCDATETIME()
    );
END;
GO

INSERT INTO map.payment_category_map (
    source_domain,
    source_payment_category,
    reporting_payment_category,
    payment_category_group,
    claims_expense_note_line,
    include_in_claim_cost_flag,
    review_required_flag,
    display_order
)
SELECT *
FROM (
    VALUES
    ('claim_payment_category', 'Weekly Compensation', 'Weekly Compensation', 'Income Replacement', 'Weekly Compensation', 1, 0, 110),
    ('claim_payment_category', 'Medical', 'Medical and Treatment', 'Treatment and Care', 'Medical and Treatment', 1, 0, 120),
    ('claim_payment_category', 'Rehabilitation', 'Rehabilitation', 'Return to Work Support', 'Rehabilitation', 1, 0, 130),
    ('claim_payment_category', 'Legal', 'Legal', 'Legal and Settlement', 'Legal', 1, 0, 140),
    ('claim_payment_category', 'Common Law Settlement', 'Common Law Settlement', 'Legal and Settlement', 'Common Law Settlement', 1, 0, 150),
    ('claim_payment_category', 'Other', 'Other', 'Other Claim Costs', 'Other', 1, 0, 190),
    ('claim_payment_category', 'Treatment - legacy code', 'Medical and Treatment', 'Treatment and Care', 'Medical and Treatment - Legacy Code Review', 1, 1, 990)
) AS seed (
    source_domain,
    source_payment_category,
    reporting_payment_category,
    payment_category_group,
    claims_expense_note_line,
    include_in_claim_cost_flag,
    review_required_flag,
    display_order
)
WHERE NOT EXISTS (
    SELECT 1
    FROM map.payment_category_map AS existing
    WHERE existing.source_domain = seed.source_domain
      AND existing.source_payment_category = seed.source_payment_category
);
GO

SELECT
    source_domain,
    source_payment_category,
    reporting_payment_category,
    payment_category_group,
    claims_expense_note_line,
    include_in_claim_cost_flag,
    review_required_flag,
    display_order,
    active_flag
FROM map.payment_category_map
ORDER BY
    display_order,
    source_payment_category;
GO


/*
    Claim and injury classification mappings.

    Maps raw operational classifications into controlled reporting values.
    This supports conformed claims, incident analysis, Power BI filtering,
    FOI-style grouping, and claims trend analysis.
*/

IF OBJECT_ID('map.operational_classification_map', 'U') IS NULL
BEGIN
    CREATE TABLE map.operational_classification_map (
        operational_classification_map_id INT IDENTITY(1,1) NOT NULL PRIMARY KEY,
        source_domain NVARCHAR(100) NOT NULL,
        source_value NVARCHAR(150) NOT NULL,
        reporting_value NVARCHAR(150) NOT NULL,
        reporting_group NVARCHAR(150) NULL,
        review_required_flag BIT NOT NULL DEFAULT 0,
        display_order INT NOT NULL,
        active_flag BIT NOT NULL DEFAULT 1,
        created_at DATETIME2(0) NOT NULL DEFAULT SYSUTCDATETIME()
    );
END;
GO

INSERT INTO map.operational_classification_map (
    source_domain,
    source_value,
    reporting_value,
    reporting_group,
    review_required_flag,
    display_order
)
SELECT *
FROM (
    VALUES
    -- Claim type mappings
    ('claim_type', 'Medical Only', 'Medical Only', 'Medical Only', 0, 110),
    ('claim_type', 'Lost Time', 'Lost Time', 'Lost Time', 0, 120),
    ('claim_type', 'Common Law', 'Common Law', 'Common Law', 0, 130),
    ('claim_type', 'Other', 'Other', 'Other Claim Type', 0, 190),
    ('claim_type', 'Legacy manual claim type', 'Other', 'Other Claim Type', 1, 990),

    -- Claim status mappings
    ('claim_status', 'Lodged', 'Lodged', 'Open or Pending', 0, 210),
    ('claim_status', 'Pending Liability Decision', 'Pending Liability Decision', 'Open or Pending', 0, 220),
    ('claim_status', 'Open', 'Open', 'Open or Pending', 0, 230),
    ('claim_status', 'Active', 'Active', 'Active', 0, 240),
    ('claim_status', 'Closed', 'Closed', 'Closed', 0, 250),
    ('claim_status', 'Rejected', 'Rejected', 'Rejected', 0, 260),

    -- Liability status mappings
    ('liability_status', 'Accepted', 'Accepted', 'Accepted', 0, 310),
    ('liability_status', 'Pending', 'Pending', 'Pending', 0, 320),
    ('liability_status', 'Rejected', 'Rejected', 'Rejected', 0, 330),

    -- Incident status mappings
    ('incident_status', 'Open', 'Open', 'Open', 0, 610),
    ('incident_status', 'Under Review', 'Under Review', 'Under Review', 0, 620),
    ('incident_status', 'Closed', 'Closed', 'Closed', 0, 630),


    -- Injury type mappings
    ('injury_type', 'Sprain or strain', 'Sprain or Strain', 'Physical Injury', 0, 410),
    ('injury_type', 'Contusion', 'Contusion', 'Physical Injury', 0, 420),
    ('injury_type', 'Fracture', 'Fracture', 'Physical Injury', 0, 430),
    ('injury_type', 'Laceration', 'Laceration', 'Physical Injury', 0, 440),
    ('injury_type', 'Burn', 'Burn', 'Physical Injury', 0, 450),
    ('injury_type', 'Respiratory condition', 'Respiratory Condition', 'Physical Injury', 0, 460),
    ('injury_type', 'Psychological injury', 'Psychological Injury', 'Psychological Injury', 0, 470),
    ('injury_type', 'Other/Unclear', 'Other or Unclear', 'Review or Other', 1, 490),
    ('injury_type', 'Legacy injury code', 'Other or Unclear', 'Review or Other', 1, 990),
    ('injury_type', 'Musculoskeletal strain - legacy', 'Sprain or Strain', 'Physical Injury', 1, 991),


    -- Psychological/physical flag mappings
    ('psychological_physical_flag', 'Physical', 'Physical', 'Physical Injury', 0, 510),
    ('psychological_physical_flag', 'Psychological', 'Psychological', 'Psychological Injury', 0, 520),
    ('psychological_physical_flag', 'Other', 'Other or Unclear', 'Review or Other', 1, 990)
) AS seed (
    source_domain,
    source_value,
    reporting_value,
    reporting_group,
    review_required_flag,
    display_order
)
WHERE NOT EXISTS (
    SELECT 1
    FROM map.operational_classification_map AS existing
    WHERE existing.source_domain = seed.source_domain
      AND existing.source_value = seed.source_value
);
GO

SELECT
    source_domain,
    source_value,
    reporting_value,
    reporting_group,
    review_required_flag,
    display_order,
    active_flag
FROM map.operational_classification_map
ORDER BY
    source_domain,
    display_order,
    source_value;
GO


/*
    Reporting and privacy classification mappings.

    Supports FOI-style request handling, disclosure review controls,
    privacy-aware reporting, and small-count suppression rules.
*/

IF OBJECT_ID('map.reporting_privacy_classification_map', 'U') IS NULL
BEGIN
    CREATE TABLE map.reporting_privacy_classification_map (
        reporting_privacy_classification_map_id INT IDENTITY(1,1) NOT NULL PRIMARY KEY,
        source_domain NVARCHAR(100) NOT NULL,
        source_value NVARCHAR(150) NOT NULL,
        reporting_value NVARCHAR(150) NOT NULL,
        reporting_group NVARCHAR(150) NULL,
        disclosure_review_required_flag BIT NOT NULL DEFAULT 0,
        external_release_allowed_flag BIT NOT NULL DEFAULT 0,
        small_count_suppression_threshold INT NULL,
        review_required_flag BIT NOT NULL DEFAULT 0,
        display_order INT NOT NULL,
        active_flag BIT NOT NULL DEFAULT 1,
        created_at DATETIME2(0) NOT NULL DEFAULT SYSUTCDATETIME()
    );
END;
GO

INSERT INTO map.reporting_privacy_classification_map (
    source_domain,
    source_value,
    reporting_value,
    reporting_group,
    disclosure_review_required_flag,
    external_release_allowed_flag,
    small_count_suppression_threshold,
    review_required_flag,
    display_order
)
SELECT *
FROM (
    VALUES
    -- Request type mappings
    ('request_type', 'FOI-style', 'FOI-style', 'External Disclosure', 1, 0, 5, 1, 110),
    ('request_type', 'Regulatory', 'Regulatory', 'Formal Reporting', 1, 1, NULL, 0, 120),
    ('request_type', 'National body submission', 'National Body Submission', 'Formal Reporting', 1, 1, NULL, 0, 130),
    ('request_type', 'Partner', 'Partner', 'Partner Reporting', 1, 1, NULL, 0, 140),
    ('request_type', 'Finance', 'Finance', 'Financial Reporting', 0, 1, NULL, 0, 150),
    ('request_type', 'Operational', 'Operational', 'Operational Support', 0, 1, NULL, 0, 160),

    -- Personal information request flag mappings
    ('personal_information_requested_flag', '1', 'Personal Information Requested', 'Privacy Review Required', 1, 0, 5, 1, 210),
    ('personal_information_requested_flag', '0', 'No Personal Information Requested', 'Standard Reporting Control', 0, 1, NULL, 0, 220),

    -- Disclosure review flag mappings
    ('disclosure_review_required_flag', '1', 'Disclosure Review Required', 'Privacy Review Required', 1, 0, 5, 1, 310),
    ('disclosure_review_required_flag', '0', 'Disclosure Review Not Required', 'Standard Reporting Control', 0, 1, NULL, 0, 320),

    -- Sensitive field category mappings
    ('sensitive_field_category', 'worker_identifier', 'Worker Identifier', 'Direct Identifier', 1, 0, NULL, 1, 410),
    ('sensitive_field_category', 'employee_number', 'Employee Number', 'Direct Identifier', 1, 0, NULL, 1, 420),
    ('sensitive_field_category', 'claim_number', 'Claim Number', 'Source-System Traceability Identifier', 1, 0, NULL, 1, 430),
    ('sensitive_field_category', 'payment_level_financial_data', 'Payment-Level Financial Data', 'Sensitive Operational Financial Data', 1, 0, NULL, 1, 440),
    ('sensitive_field_category', 'psychological_injury', 'Psychological Injury', 'Sensitive Health Information', 1, 0, 5, 1, 450)
) AS seed (
    source_domain,
    source_value,
    reporting_value,
    reporting_group,
    disclosure_review_required_flag,
    external_release_allowed_flag,
    small_count_suppression_threshold,
    review_required_flag,
    display_order
)
WHERE NOT EXISTS (
    SELECT 1
    FROM map.reporting_privacy_classification_map AS existing
    WHERE existing.source_domain = seed.source_domain
      AND existing.source_value = seed.source_value
);
GO

SELECT
    source_domain,
    source_value,
    reporting_value,
    reporting_group,
    disclosure_review_required_flag,
    external_release_allowed_flag,
    small_count_suppression_threshold,
    review_required_flag,
    display_order,
    active_flag
FROM map.reporting_privacy_classification_map
ORDER BY
    source_domain,
    display_order,
    source_value;
GO


/*
    Performance indicator methodology mappings.

    Defines controlled performance indicator methods for later SQL views,
    Excel reporting, and Power BI performance pages.
*/

IF OBJECT_ID('map.performance_indicator_method_map', 'U') IS NULL
BEGIN
    CREATE TABLE map.performance_indicator_method_map (
        performance_indicator_method_map_id INT IDENTITY(1,1) NOT NULL PRIMARY KEY,
        indicator_code NVARCHAR(50) NOT NULL,
        indicator_name NVARCHAR(200) NOT NULL,
        indicator_group NVARCHAR(100) NOT NULL,
        numerator_definition NVARCHAR(500) NULL,
        denominator_definition NVARCHAR(500) NULL,
        calculation_method NVARCHAR(1000) NOT NULL,
        target_direction NVARCHAR(50) NULL,
        reporting_unit NVARCHAR(50) NULL,
        display_order INT NOT NULL,
        active_flag BIT NOT NULL DEFAULT 1,
        created_at DATETIME2(0) NOT NULL DEFAULT SYSUTCDATETIME()
    );
END;
GO

INSERT INTO map.performance_indicator_method_map (
    indicator_code,
    indicator_name,
    indicator_group,
    numerator_definition,
    denominator_definition,
    calculation_method,
    target_direction,
    reporting_unit,
    display_order
)
SELECT *
FROM (
    VALUES
    (
        'PI_SERIOUS_INJURY_RATE',
        'Serious injury incidence rate',
        'Work Health and Safety',
        'Number of serious incidents in the reporting period',
        'FTE for the reporting period',
        'Serious incidents divided by FTE, multiplied by 1,000',
        'Lower is better',
        'Rate per 1,000 FTE',
        110
    ),
    (
        'PI_RTW_RATE',
        'Return-to-work rate',
        'Return to Work',
        'Number of injury management cases with an actual return-to-work date',
        'Number of injury management cases requiring return-to-work tracking',
        'Cases with actual return-to-work date divided by cases requiring return-to-work tracking',
        'Higher is better',
        'Percentage',
        120
    ),
    (
        'PI_AVG_DAYS_LOST',
        'Average days lost',
        'Return to Work',
        'Total initial days lost for lost-time claims',
        'Number of lost-time claims',
        'Total initial days lost divided by lost-time claim count',
        'Lower is better',
        'Days',
        130
    ),
    (
        'PI_CLAIMS_CONFORMANCE',
        'Claims management conformance rating',
        'Assurance',
        'Average claims management conformance score',
        'Target claims management conformance score',
        'Average actual score compared with target score',
        'Higher is better',
        'Score',
        210
    ),
    (
        'PI_REHAB_CONFORMANCE',
        'Rehabilitation management conformance rating',
        'Assurance',
        'Average rehabilitation management conformance score',
        'Target rehabilitation management conformance score',
        'Average actual score compared with target score',
        'Higher is better',
        'Score',
        220
    ),
    (
        'PI_ASSET_LIABILITY_RATIO',
        'Asset-to-liability ratio',
        'Financial Sustainability',
        'Financial assets or available fund balance',
        'Outstanding claims liability',
        'Available financial assets divided by outstanding claims liability',
        'Higher is better',
        'Ratio',
        310
    ),
    (
        'PI_OBLIGATIONS_ON_TIME',
        'Reporting obligations completed by due date',
        'Reporting Obligations',
        'Number of submitted obligations completed on or before due date',
        'Number of obligations due in the reporting period',
        'On-time submitted obligations divided by obligations due',
        'Higher is better',
        'Percentage',
        410
    )
) AS seed (
    indicator_code,
    indicator_name,
    indicator_group,
    numerator_definition,
    denominator_definition,
    calculation_method,
    target_direction,
    reporting_unit,
    display_order
)
WHERE NOT EXISTS (
    SELECT 1
    FROM map.performance_indicator_method_map AS existing
    WHERE existing.indicator_code = seed.indicator_code
);
GO

SELECT
    indicator_code,
    indicator_name,
    indicator_group,
    numerator_definition,
    denominator_definition,
    calculation_method,
    target_direction,
    reporting_unit,
    display_order,
    active_flag
FROM map.performance_indicator_method_map
ORDER BY
    display_order,
    indicator_code;
GO


USE WorkersCompReporting;
GO

SELECT
    'map.financial_statement_line_map' AS table_name,
    COUNT(*) AS row_count
FROM map.financial_statement_line_map

UNION ALL

SELECT
    'map.payment_category_map',
    COUNT(*)
FROM map.payment_category_map

UNION ALL

SELECT
    'map.operational_classification_map',
    COUNT(*)
FROM map.operational_classification_map

UNION ALL

SELECT
    'map.reporting_privacy_classification_map',
    COUNT(*)
FROM map.reporting_privacy_classification_map

UNION ALL

SELECT
    'map.performance_indicator_method_map',
    COUNT(*)
FROM map.performance_indicator_method_map;
GO
