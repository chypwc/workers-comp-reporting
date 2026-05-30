USE WorkersCompReporting;
GO

-- One row per loading run.
-- Example: one batch for loading all 2025-06 Excel extracts.
IF OBJECT_ID('dq.load_batch', 'U') IS NULL
BEGIN
    CREATE TABLE dq.load_batch (
        load_batch_id INT IDENTITY(1,1) NOT NULL PRIMARY KEY,
        batch_name NVARCHAR(200) NOT NULL,
        reporting_period NVARCHAR(20) NULL,
        extract_date DATE NULL,
        load_started_at DATETIME2(0) NOT NULL DEFAULT SYSUTCDATETIME(),
        load_completed_at DATETIME2(0) NULL,
        load_status NVARCHAR(50) NOT NULL DEFAULT 'Started',
        loaded_by NVARCHAR(200) NULL,
        notes NVARCHAR(1000) NULL
    );
END;
GO

-- One row per source file loaded into SQL.
-- This lets us reconcile SharePoint files to SQL raw tables.
IF OBJECT_ID('dq.load_file_audit', 'U') IS NULL
BEGIN
    CREATE TABLE dq.load_file_audit (
        load_file_audit_id INT IDENTITY(1,1) NOT NULL PRIMARY KEY,
        load_batch_id INT NOT NULL,
        source_file_name NVARCHAR(260) NOT NULL,
        source_sheet_name NVARCHAR(128) NULL,
        source_system NVARCHAR(200) NULL,
        extract_type NVARCHAR(100) NULL,
        reporting_period NVARCHAR(20) NULL,
        extract_date DATE NULL,
        target_schema_name SYSNAME NOT NULL,
        target_table_name SYSNAME NOT NULL,
        source_row_count INT NULL,
        loaded_row_count INT NULL,
        rejected_row_count INT NULL,
        load_status NVARCHAR(50) NOT NULL,
        loaded_at DATETIME2(0) NOT NULL DEFAULT SYSUTCDATETIME(),
        source_file_hash NVARCHAR(128) NULL,
        notes NVARCHAR(1000) NULL,

        CONSTRAINT FK_load_file_audit_load_batch
            FOREIGN KEY (load_batch_id)
            REFERENCES dq.load_batch(load_batch_id)
    );
END;
GO

-- Optional row-level or column-level load errors.
-- We may have zero rows here if all generated extracts load cleanly.
IF OBJECT_ID('dq.load_error_log', 'U') IS NULL
BEGIN
    CREATE TABLE dq.load_error_log (
        load_error_log_id INT IDENTITY(1,1) NOT NULL PRIMARY KEY,
        load_file_audit_id INT NOT NULL,
        source_row_number INT NULL,
        source_column_name NVARCHAR(128) NULL,
        error_type NVARCHAR(100) NOT NULL,
        error_message NVARCHAR(1000) NOT NULL,
        raw_value NVARCHAR(1000) NULL,
        logged_at DATETIME2(0) NOT NULL DEFAULT SYSUTCDATETIME(),

        CONSTRAINT FK_load_error_log_load_file_audit
            FOREIGN KEY (load_file_audit_id)
            REFERENCES dq.load_file_audit(load_file_audit_id)
    );
END;
GO

-- Check the audit tables were created.
SELECT
    s.name AS schema_name,
    t.name AS table_name
FROM sys.tables AS t
INNER JOIN sys.schemas AS s
    ON t.schema_id = s.schema_id
WHERE s.name = 'dq'
  AND t.name IN ('load_batch', 'load_file_audit', 'load_error_log')
ORDER BY t.name;
