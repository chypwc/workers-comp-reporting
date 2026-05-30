USE WorkersCompReporting;
GO

/*
    Export load file audit results.

    Purpose:
    - provide a reusable query for exporting the latest file-level load audit
      results for a reporting period;
    - support SharePoint 02_Load_Logs upload;
    - show whether each source file reconciles to its loaded SQL raw table.
*/

DECLARE @reporting_period NVARCHAR(20) = '2025-06';
DECLARE @batch_name NVARCHAR(200) = CONCAT(@reporting_period, ' raw extract load');
DECLARE @load_batch_id INT;

SELECT @load_batch_id = MAX(load_batch_id)
FROM dq.load_batch
WHERE batch_name = @batch_name;

IF @load_batch_id IS NULL
BEGIN
    THROW 50001, 'Load batch not found. Run sql/00_admin/02_assign_raw_load_batch.sql first.', 1;
END;

SELECT
    b.load_batch_id,
    b.batch_name,
    b.reporting_period,
    b.extract_date AS batch_extract_date,
    b.load_started_at,
    b.load_completed_at,
    b.load_status AS batch_load_status,
    b.loaded_by,

    a.source_file_name,
    a.source_sheet_name,
    a.source_system,
    a.extract_type,
    a.extract_date,
    a.target_schema_name,
    a.target_table_name,
    a.source_row_count,
    a.loaded_row_count,
    a.rejected_row_count,
    a.load_status AS file_load_status,
    a.loaded_at AS file_loaded_at,

    CASE
        WHEN a.source_row_count = a.loaded_row_count
             AND a.rejected_row_count = 0
        THEN 'Pass'
        ELSE 'Review'
    END AS load_completeness_status,

    a.notes
FROM dq.load_file_audit AS a
INNER JOIN dq.load_batch AS b
    ON a.load_batch_id = b.load_batch_id
WHERE a.load_batch_id = @load_batch_id
ORDER BY
    a.target_table_name,
    a.source_file_name;
GO
