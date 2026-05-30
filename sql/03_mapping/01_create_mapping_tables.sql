USE WorkersCompReporting;
GO

/*
    Entity key mapping tables.

    These tables create SQL-controlled surrogate keys from raw source extracts.
    Raw source IDs and business-facing numbers are preserved for lineage, but
    staging, integration, marts, Power BI, and controlled extracts should use
    the generated *_key values wherever practical.

    These key maps are persistent crosswalk tables. They should not be truncated
    during normal loads. New source entities receive new SQL keys, while existing
    source entities keep their previously assigned keys.
*/

IF OBJECT_ID('map.worker_key_map', 'U') IS NULL
BEGIN
    CREATE TABLE map.worker_key_map (
        worker_key INT IDENTITY(1,1) NOT NULL PRIMARY KEY,
        source_worker_id NVARCHAR(50) NULL,
        employee_number NVARCHAR(50) NULL,
        worker_surrogate_id NVARCHAR(50) NULL,
        first_load_batch_id INT NULL,
        created_at DATETIME2(0) NOT NULL DEFAULT SYSUTCDATETIME()
    );
END;
GO

IF OBJECT_ID('map.agency_key_map', 'U') IS NULL
BEGIN
    CREATE TABLE map.agency_key_map (
        agency_key INT IDENTITY(1,1) NOT NULL PRIMARY KEY,
        agency_source_code NVARCHAR(50) NULL,
        agency_reporting_name NVARCHAR(250) NULL,
        first_load_batch_id INT NULL,
        created_at DATETIME2(0) NOT NULL DEFAULT SYSUTCDATETIME()
    );
END;
GO

IF OBJECT_ID('map.business_unit_key_map', 'U') IS NULL
BEGIN
    CREATE TABLE map.business_unit_key_map (
        business_unit_key INT IDENTITY(1,1) NOT NULL PRIMARY KEY,
        agency_key INT NULL,
        agency_source_code NVARCHAR(50) NULL,
        business_unit_source_code NVARCHAR(50) NULL,
        business_unit_reporting_name NVARCHAR(250) NULL,
        first_load_batch_id INT NULL,
        created_at DATETIME2(0) NOT NULL DEFAULT SYSUTCDATETIME()
    );
END;
GO

IF OBJECT_ID('map.workplace_key_map', 'U') IS NULL
BEGIN
    CREATE TABLE map.workplace_key_map (
        workplace_key INT IDENTITY(1,1) NOT NULL PRIMARY KEY,
        agency_key INT NULL,
        business_unit_key INT NULL,
        agency_source_code NVARCHAR(50) NULL,
        business_unit_source_code NVARCHAR(50) NULL,
        workplace_source_code NVARCHAR(50) NULL,
        workplace_reporting_name NVARCHAR(250) NULL,
        first_load_batch_id INT NULL,
        created_at DATETIME2(0) NOT NULL DEFAULT SYSUTCDATETIME()
    );
END;
GO

IF OBJECT_ID('map.incident_key_map', 'U') IS NULL
BEGIN
    CREATE TABLE map.incident_key_map (
        incident_key INT IDENTITY(1,1) NOT NULL PRIMARY KEY,
        source_incident_id NVARCHAR(50) NULL,
        incident_number NVARCHAR(50) NULL,
        worker_key INT NULL,
        workplace_key INT NULL,
        first_load_batch_id INT NULL,
        created_at DATETIME2(0) NOT NULL DEFAULT SYSUTCDATETIME()
    );
END;
GO

IF OBJECT_ID('map.claim_key_map', 'U') IS NULL
BEGIN
    CREATE TABLE map.claim_key_map (
        claim_key INT IDENTITY(1,1) NOT NULL PRIMARY KEY,
        source_claim_id NVARCHAR(50) NULL,
        claim_number NVARCHAR(50) NULL,
        incident_key INT NULL,
        worker_key INT NULL,
        workplace_key INT NULL,
        first_load_batch_id INT NULL,
        created_at DATETIME2(0) NOT NULL DEFAULT SYSUTCDATETIME()
    );
END;
GO

IF OBJECT_ID('map.claim_status_history_key_map', 'U') IS NULL
BEGIN
    CREATE TABLE map.claim_status_history_key_map (
        claim_status_history_key INT IDENTITY(1,1) NOT NULL PRIMARY KEY,
        raw_status_history_record_id BIGINT NULL,
        source_claim_status_history_id NVARCHAR(50) NULL,
        claim_key INT NULL,
        first_load_batch_id INT NULL,
        created_at DATETIME2(0) NOT NULL DEFAULT SYSUTCDATETIME()
    );
END;
GO

IF OBJECT_ID('map.injury_management_case_key_map', 'U') IS NULL
BEGIN
    CREATE TABLE map.injury_management_case_key_map (
        case_key INT IDENTITY(1,1) NOT NULL PRIMARY KEY,
        source_case_id NVARCHAR(50) NULL,
        case_number NVARCHAR(50) NULL,
        incident_key INT NULL,
        claim_key INT NULL,
        worker_key INT NULL,
        workplace_key INT NULL,
        first_load_batch_id INT NULL,
        created_at DATETIME2(0) NOT NULL DEFAULT SYSUTCDATETIME()
    );
END;
GO

IF OBJECT_ID('map.payment_key_map', 'U') IS NULL
BEGIN
    CREATE TABLE map.payment_key_map (
        payment_key INT IDENTITY(1,1) NOT NULL PRIMARY KEY,
        raw_payment_record_id BIGINT NULL,
        source_payment_id NVARCHAR(50) NULL,
        claim_key INT NULL,
        worker_key INT NULL,
        workplace_key INT NULL,
        first_load_batch_id INT NULL,
        created_at DATETIME2(0) NOT NULL DEFAULT SYSUTCDATETIME()
    );
END;
GO

IF OBJECT_ID('map.ledger_key_map', 'U') IS NULL
BEGIN
    CREATE TABLE map.ledger_key_map (
        ledger_key INT IDENTITY(1,1) NOT NULL PRIMARY KEY,
        source_gl_id NVARCHAR(50) NULL,
        journal_id NVARCHAR(50) NULL,
        first_load_batch_id INT NULL,
        created_at DATETIME2(0) NOT NULL DEFAULT SYSUTCDATETIME()
    );
END;
GO

IF OBJECT_ID('map.budget_key_map', 'U') IS NULL
BEGIN
    CREATE TABLE map.budget_key_map (
        budget_key INT IDENTITY(1,1) NOT NULL PRIMARY KEY,
        source_budget_id NVARCHAR(50) NULL,
        first_load_batch_id INT NULL,
        created_at DATETIME2(0) NOT NULL DEFAULT SYSUTCDATETIME()
    );
END;
GO

IF OBJECT_ID('map.valuation_key_map', 'U') IS NULL
BEGIN
    CREATE TABLE map.valuation_key_map (
        valuation_key INT IDENTITY(1,1) NOT NULL PRIMARY KEY,
        source_valuation_id NVARCHAR(50) NULL,
        first_load_batch_id INT NULL,
        created_at DATETIME2(0) NOT NULL DEFAULT SYSUTCDATETIME()
    );
END;
GO

IF OBJECT_ID('map.investment_income_key_map', 'U') IS NULL
BEGIN
    CREATE TABLE map.investment_income_key_map (
        investment_income_key INT IDENTITY(1,1) NOT NULL PRIMARY KEY,
        source_investment_id NVARCHAR(50) NULL,
        first_load_batch_id INT NULL,
        created_at DATETIME2(0) NOT NULL DEFAULT SYSUTCDATETIME()
    );
END;
GO

IF OBJECT_ID('map.conformance_assessment_key_map', 'U') IS NULL
BEGIN
    CREATE TABLE map.conformance_assessment_key_map (
        conformance_assessment_key INT IDENTITY(1,1) NOT NULL PRIMARY KEY,
        source_assessment_id NVARCHAR(50) NULL,
        agency_key INT NULL,
        first_load_batch_id INT NULL,
        created_at DATETIME2(0) NOT NULL DEFAULT SYSUTCDATETIME()
    );
END;
GO

IF OBJECT_ID('map.reporting_request_key_map', 'U') IS NULL
BEGIN
    CREATE TABLE map.reporting_request_key_map (
        reporting_request_key INT IDENTITY(1,1) NOT NULL PRIMARY KEY,
        source_request_id NVARCHAR(50) NULL,
        request_reference NVARCHAR(50) NULL,
        first_load_batch_id INT NULL,
        created_at DATETIME2(0) NOT NULL DEFAULT SYSUTCDATETIME()
    );
END;
GO

IF OBJECT_ID('map.reporting_obligation_key_map', 'U') IS NULL
BEGIN
    CREATE TABLE map.reporting_obligation_key_map (
        reporting_obligation_key INT IDENTITY(1,1) NOT NULL PRIMARY KEY,
        source_obligation_id NVARCHAR(50) NULL,
        first_load_batch_id INT NULL,
        created_at DATETIME2(0) NOT NULL DEFAULT SYSUTCDATETIME()
    );
END;
GO

SELECT
    s.name AS schema_name,
    t.name AS table_name
FROM sys.tables AS t
INNER JOIN sys.schemas AS s
    ON t.schema_id = s.schema_id
WHERE s.name = 'map'
  AND t.name LIKE '%key_map'
ORDER BY
    t.name;
GO
