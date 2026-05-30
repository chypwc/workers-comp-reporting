USE WorkersCompReporting;
GO

/*
    Data quality result tables.

    These tables store the outcomes of SQL data quality checks so results can
    be exported to Excel, uploaded to SharePoint, and later used in Power BI.
*/

IF OBJECT_ID('dq.data_quality_check_run', 'U') IS NULL
BEGIN
    CREATE TABLE dq.data_quality_check_run (
        check_run_id INT IDENTITY(1,1) NOT NULL PRIMARY KEY,
        load_batch_id INT NULL,
        check_run_name NVARCHAR(200) NOT NULL,
        check_run_started_at DATETIME2(0) NOT NULL DEFAULT SYSUTCDATETIME(),
        check_run_status NVARCHAR(50) NOT NULL DEFAULT 'Started',
        notes NVARCHAR(1000) NULL
    );
END;
GO

IF OBJECT_ID('dq.data_quality_check_result', 'U') IS NULL
BEGIN
    CREATE TABLE dq.data_quality_check_result (
        check_result_id INT IDENTITY(1,1) NOT NULL PRIMARY KEY,
        check_run_id INT NOT NULL,
        load_batch_id INT NULL,

        check_id NVARCHAR(50) NOT NULL,
        check_name NVARCHAR(250) NOT NULL,
        check_category NVARCHAR(100) NULL,
        source_schema_name NVARCHAR(50) NULL,
        source_table_name NVARCHAR(150) NULL,

        severity NVARCHAR(50) NULL,
        failed_record_count INT NOT NULL DEFAULT 0,
        check_status NVARCHAR(50) NOT NULL,
        expected_result NVARCHAR(100) NULL,
        business_impact NVARCHAR(500) NULL,
        recommended_action NVARCHAR(500) NULL,

        created_at DATETIME2(0) NOT NULL DEFAULT SYSUTCDATETIME(),

        CONSTRAINT FK_data_quality_check_result_run
            FOREIGN KEY (check_run_id)
            REFERENCES dq.data_quality_check_run(check_run_id)
    );
END;
GO

SELECT
    s.name AS schema_name,
    t.name AS table_name
FROM sys.tables AS t
INNER JOIN sys.schemas AS s
    ON t.schema_id = s.schema_id
WHERE s.name = 'dq'
  AND t.name IN (
      'data_quality_check_run',
      'data_quality_check_result'
  )
ORDER BY t.name;
GO
