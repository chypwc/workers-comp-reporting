USE WorkersCompReporting;
GO

/*
    Optional cleanup for SSMS-created date-suffixed raw import tables.

    Run this only after the source rows have been copied into the stable
    raw.* tables and load reconciliation has passed.
*/

DECLARE @reporting_period NVARCHAR(20) = '2025-06';
DECLARE @extract_date DATE = '2025-07-03';
DECLARE @reporting_period_token NVARCHAR(10) = REPLACE(@reporting_period, '-', '');
DECLARE @extract_date_token NVARCHAR(10) = FORMAT(@extract_date, 'yyyyMMdd');
DECLARE @suffix NVARCHAR(25) = @reporting_period_token + N'_' + @extract_date_token;
DECLARE @sql NVARCHAR(MAX);

SET @sql = N'
DROP TABLE IF EXISTS raw.' + QUOTENAME(N'agencies_workplaces_reference_' + @suffix) + N';
DROP TABLE IF EXISTS raw.' + QUOTENAME(N'worker_reference_' + @suffix) + N';
DROP TABLE IF EXISTS raw.' + QUOTENAME(N'hr_fte_reference_' + @suffix) + N';
DROP TABLE IF EXISTS raw.' + QUOTENAME(N'incident_extract_' + @suffix) + N';
DROP TABLE IF EXISTS raw.' + QUOTENAME(N'claims_extract_' + @suffix) + N';
DROP TABLE IF EXISTS raw.' + QUOTENAME(N'claim_status_history_' + @suffix) + N';
DROP TABLE IF EXISTS raw.' + QUOTENAME(N'injury_management_cases_' + @suffix) + N';
DROP TABLE IF EXISTS raw.' + QUOTENAME(N'claim_payments_' + @suffix) + N';
DROP TABLE IF EXISTS raw.' + QUOTENAME(N'general_ledger_' + @suffix) + N';
DROP TABLE IF EXISTS raw.' + QUOTENAME(N'investment_income_' + @suffix) + N';
DROP TABLE IF EXISTS raw.' + QUOTENAME(N'budget_extract_' + @suffix) + N';
DROP TABLE IF EXISTS raw.' + QUOTENAME(N'claim_liability_valuation_' + @suffix) + N';
DROP TABLE IF EXISTS raw.' + QUOTENAME(N'conformance_assessments_' + @suffix) + N';
DROP TABLE IF EXISTS raw.' + QUOTENAME(N'reporting_requests_' + @suffix) + N';
DROP TABLE IF EXISTS raw.' + QUOTENAME(N'reporting_obligations_' + @suffix) + N';';

EXEC sys.sp_executesql @sql;
GO
