USE WorkersCompReporting;
GO

/*
    Insert one file-level audit record for each source extract loaded in the
    configured raw extract batch.

    This script deletes existing audit records for the batch before inserting,
    so it can be rerun without duplicating the 15 file audit rows.
*/

DECLARE @reporting_period NVARCHAR(20) = '2025-06';
DECLARE @extract_date DATE = '2025-07-03';
DECLARE @reporting_period_token NVARCHAR(10) = REPLACE(@reporting_period, '-', '');
DECLARE @extract_date_token NVARCHAR(10) = FORMAT(@extract_date, 'yyyyMMdd');
DECLARE @batch_name NVARCHAR(200) = CONCAT(@reporting_period, ' raw extract load');
DECLARE @load_batch_id INT;

SELECT @load_batch_id = MAX(load_batch_id)
FROM dq.load_batch
WHERE batch_name = @batch_name;

IF @load_batch_id IS NULL
BEGIN
    THROW 50001, 'Load batch not found. Run sql/00_admin/02_assign_raw_load_batch.sql first.', 1;
END;

DELETE FROM dq.load_file_audit
WHERE load_batch_id = @load_batch_id;

INSERT INTO dq.load_file_audit (
    load_batch_id,
    source_file_name,
    source_sheet_name,
    source_system,
    extract_type,
    reporting_period,
    extract_date,
    target_schema_name,
    target_table_name,
    source_row_count,
    loaded_row_count,
    rejected_row_count,
    load_status,
    notes
)
VALUES
(@load_batch_id, CONCAT('agencies_workplaces_reference_', @reporting_period_token, '_', @extract_date_token, '.xlsx'), 'Data', 'Organisational Reference System', 'reference_data', @reporting_period, @extract_date, 'raw', 'agencies_workplaces_reference', 90, 90, 0, 'Loaded', 'Loaded from CSV converted from SharePoint-landed Excel extract.'),
(@load_batch_id, CONCAT('worker_reference_', @reporting_period_token, '_', @extract_date_token, '.xlsx'), 'Data', 'HR System', 'reference_data', @reporting_period, @extract_date, 'raw', 'worker_reference', 3000, 3000, 0, 'Loaded', 'Loaded from CSV converted from SharePoint-landed Excel extract.'),
(@load_batch_id, CONCAT('hr_fte_reference_', @reporting_period_token, '_', @extract_date_token, '.xlsx'), 'Data', 'HR Workforce System', 'hr_fte', @reporting_period, @extract_date, 'raw', 'hr_fte_reference', 90, 90, 0, 'Loaded', 'Loaded from CSV converted from SharePoint-landed Excel extract.'),

(@load_batch_id, CONCAT('incident_extract_', @reporting_period_token, '_', @extract_date_token, '.xlsx'), 'Data', 'WHS Incident System', 'incident_extract', @reporting_period, @extract_date, 'raw', 'incident_extract', 6000, 6000, 0, 'Loaded With Expected Quality Findings', 'Includes controlled hard quality issues for SQL validation demonstration.'),
(@load_batch_id, CONCAT('claims_extract_', @reporting_period_token, '_', @extract_date_token, '.xlsx'), 'Data', 'Claims Admin System', 'claims_extract', @reporting_period, @extract_date, 'raw', 'claims_extract', 2000, 2000, 0, 'Loaded With Expected Quality Findings', 'Includes controlled hard quality issues for SQL validation demonstration.'),
(@load_batch_id, CONCAT('claim_status_history_', @reporting_period_token, '_', @extract_date_token, '.xlsx'), 'Data', 'Claims Admin System', 'claim_status_history', @reporting_period, @extract_date, 'raw', 'claim_status_history', 5751, 5751, 0, 'Loaded', 'Loaded from CSV converted from SharePoint-landed Excel extract.'),
(@load_batch_id, CONCAT('injury_management_cases_', @reporting_period_token, '_', @extract_date_token, '.xlsx'), 'Data', 'Injury Management System', 'injury_management_cases', @reporting_period, @extract_date, 'raw', 'injury_management_cases', 1499, 1499, 0, 'Loaded', 'Loaded from CSV converted from SharePoint-landed Excel extract.'),
(@load_batch_id, CONCAT('claim_payments_', @reporting_period_token, '_', @extract_date_token, '.xlsx'), 'Data', 'Claims Payment System', 'claim_payments', @reporting_period, @extract_date, 'raw', 'claim_payments', 20005, 20005, 0, 'Loaded With Expected Quality Findings', 'Includes five duplicate payment source IDs and legacy payment categories for SQL validation demonstration.'),

(@load_batch_id, CONCAT('general_ledger_', @reporting_period_token, '_', @extract_date_token, '.xlsx'), 'Data', 'Finance System', 'general_ledger', @reporting_period, @extract_date, 'raw', 'general_ledger', 13692, 13692, 0, 'Loaded With Expected Quality Findings', 'Includes controlled unmapped ledger account rows for SQL validation demonstration.'),
(@load_batch_id, CONCAT('investment_income_', @reporting_period_token, '_', @extract_date_token, '.xlsx'), 'Data', 'Finance System', 'investment_income', @reporting_period, @extract_date, 'raw', 'investment_income', 23, 23, 0, 'Loaded', 'Loaded from CSV converted from SharePoint-landed Excel extract.'),
(@load_batch_id, CONCAT('budget_extract_', @reporting_period_token, '_', @extract_date_token, '.xlsx'), 'Data', 'Budget System', 'budget_extract', @reporting_period, @extract_date, 'raw', 'budget_extract', 108, 108, 0, 'Loaded', 'Loaded from CSV converted from SharePoint-landed Excel extract.'),
(@load_batch_id, CONCAT('claim_liability_valuation_', @reporting_period_token, '_', @extract_date_token, '.xlsx'), 'Data', 'Actuarial Valuation Workbook', 'claim_liability_valuation', @reporting_period, @extract_date, 'raw', 'claim_liability_valuation', 36, 36, 0, 'Loaded', 'Loaded from CSV converted from SharePoint-landed Excel extract.'),

(@load_batch_id, CONCAT('conformance_assessments_', @reporting_period_token, '_', @extract_date_token, '.xlsx'), 'Data', 'Assurance Register', 'conformance_assessments', @reporting_period, @extract_date, 'raw', 'conformance_assessments', 72, 72, 0, 'Loaded', 'Loaded from CSV converted from SharePoint-landed Excel extract.'),
(@load_batch_id, CONCAT('reporting_requests_', @reporting_period_token, '_', @extract_date_token, '.xlsx'), 'Data', 'Reporting Request Register', 'reporting_requests', @reporting_period, @extract_date, 'raw', 'reporting_requests', 114, 114, 0, 'Loaded With Expected Quality Findings', 'Includes controlled FOI-style disclosure review defects for SQL validation demonstration.'),
(@load_batch_id, CONCAT('reporting_obligations_', @reporting_period_token, '_', @extract_date_token, '.xlsx'), 'Data', 'Reporting Obligations Register', 'reporting_obligations', @reporting_period, @extract_date, 'raw', 'reporting_obligations', 73, 73, 0, 'Loaded With Expected Quality Findings', 'Includes controlled approval status defects for SQL validation demonstration.');

SELECT
    source_file_name,
    target_table_name,
    source_row_count,
    loaded_row_count,
    rejected_row_count,
    load_status
FROM dq.load_file_audit
WHERE load_batch_id = @load_batch_id
ORDER BY target_table_name;
GO
