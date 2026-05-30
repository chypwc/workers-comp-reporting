USE WorkersCompReporting;
GO

IF NOT EXISTS (
    SELECT 1
    FROM sys.schemas
    WHERE name = 'recon'
)
BEGIN
    EXEC('CREATE SCHEMA recon');
END;
GO

IF OBJECT_ID('recon.reconciliation_run', 'U') IS NULL
BEGIN
    CREATE TABLE recon.reconciliation_run (
        reconciliation_run_id INT IDENTITY(1,1) NOT NULL PRIMARY KEY,
        load_batch_id INT NULL,
        reporting_period NVARCHAR(20) NOT NULL,
        reconciliation_run_name NVARCHAR(200) NOT NULL,
        reconciliation_category NVARCHAR(100) NOT NULL,
        run_started_at DATETIME2(0) NOT NULL DEFAULT SYSUTCDATETIME(),
        run_completed_at DATETIME2(0) NULL,
        run_status NVARCHAR(50) NOT NULL DEFAULT 'Started',
        notes NVARCHAR(1000) NULL
    );
END;
GO

IF OBJECT_ID('recon.reconciliation_result', 'U') IS NULL
BEGIN
    CREATE TABLE recon.reconciliation_result (
        reconciliation_result_id INT IDENTITY(1,1) NOT NULL PRIMARY KEY,
        reconciliation_run_id INT NOT NULL,
        reconciliation_id NVARCHAR(100) NOT NULL,
        reconciliation_name NVARCHAR(250) NOT NULL,
        source_name NVARCHAR(200) NOT NULL,
        target_name NVARCHAR(200) NOT NULL,
        source_amount DECIMAL(18, 2) NULL,
        target_amount DECIMAL(18, 2) NULL,
        variance_amount DECIMAL(18, 2) NULL,
        tolerance_amount DECIMAL(18, 2) NOT NULL DEFAULT 1.00,
        reconciliation_status NVARCHAR(50) NOT NULL,
        business_impact NVARCHAR(1000) NULL,
        recommended_action NVARCHAR(1000) NULL,
        created_at DATETIME2(0) NOT NULL DEFAULT SYSUTCDATETIME(),

        CONSTRAINT FK_reconciliation_result_run
            FOREIGN KEY (reconciliation_run_id)
            REFERENCES recon.reconciliation_run(reconciliation_run_id)
    );
END;
GO

SELECT
    s.name AS schema_name,
    t.name AS table_name
FROM sys.tables AS t
INNER JOIN sys.schemas AS s
    ON t.schema_id = s.schema_id
WHERE s.name = 'recon'
ORDER BY
    t.name;
GO



