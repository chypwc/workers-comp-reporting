USE WorkersCompReporting;
GO

/*
    Power BI validation queries.

    Purpose:
    - provide SQL control totals for validating Power BI visuals;
    - compare Power BI cards and summary tables back to curated SQL views;
    - support repeatable checks before screenshots or portfolio presentation;
    - avoid rebuilding business logic inside Power BI without validation.

    Main sources:
    - dbo.vw_claims_operational_summary;
    - dbo.vw_return_to_work_summary;
    - dbo.vw_claims_financial_summary;
    - dbo.vw_claims_expense_note;
    - dbo.vw_statement_of_performance;
    - dbo.vw_data_quality_summary;
    - dbo.vw_reporting_obligation_status;
    - dbo.vw_source_reconciliation_summary;
    - dbo.vw_foi_extract_deidentified.

    Important:
    - this script validates Power BI outputs;
    - it should query curated views only;
    - totals here should match Power BI cards, tables, and page-level summaries.
*/

/*
    Power BI validation: Operational and return-to-work totals.

    Purpose:
    - validate operational claims and return-to-work KPI cards;
    - provide compact SQL control totals for Power BI DAX measures;
    - keep this as a QA/audit helper, not a chart source.
*/

SELECT
    'Operational Claims' AS validation_area,
    SUM(claim_count) AS total_claim_count,
    SUM(lost_time_claim_count) AS total_lost_time_claim_count,
    SUM(serious_incident_claim_count) AS total_serious_incident_claim_count,
    SUM(claim_classification_review_count) AS claim_review_count,
    SUM(incident_classification_review_count) AS incident_review_count
FROM dbo.vw_claims_operational_summary;

SELECT
    'Return to Work' AS validation_area,
    SUM(claim_count) AS total_claim_count,
    SUM(claims_with_injury_management_count) AS claims_with_injury_management_count,
    SUM(claims_with_active_injury_management_count) AS claims_with_active_injury_management_count,
    SUM(return_to_work_plan_required_count) AS rtw_plan_required_count,
    SUM(return_to_work_achieved_count) AS rtw_achieved_count,
    CAST(
        SUM(return_to_work_achieved_count) * 1.0
        / NULLIF(SUM(return_to_work_plan_required_count), 0)
        AS DECIMAL(10, 4)
    ) AS return_to_work_rate,
    SUM(lost_time_claim_count) AS lost_time_claim_count,
    SUM(total_days_lost) AS total_days_lost
FROM dbo.vw_return_to_work_summary;
GO


/*
    Power BI validation: Financial and performance totals.

    Purpose:
    - validate financial and performance KPI cards;
    - compare Power BI DAX measures back to curated SQL view totals;
    - keep financial and performance control totals in one compact block.
*/

SELECT
    'Claims Financial' AS validation_area,
    SUM(gross_payment_amount) AS gross_payment_amount,
    SUM(recovery_amount) AS recovery_amount,
    SUM(gst_amount) AS gst_amount,
    SUM(net_payment_amount) AS net_payment_amount,
    SUM(claim_cost_amount) AS claim_cost_amount,
    SUM(high_cost_claim_count) AS high_cost_claim_count,
    SUM(duplicate_extra_payment_row_count) AS duplicate_extra_payment_row_count,
    SUM(payment_category_review_required_count) AS payment_category_review_required_count,
    SUM(payment_review_claim_count) AS payment_review_claim_count,
    SUM(claim_classification_review_count) AS claim_classification_review_count
FROM dbo.vw_claims_financial_summary;

SELECT
    'Claims Expense Note' AS validation_area,
    SUM(claim_cost_amount) AS claims_expense_note_amount,
    SUM(payment_row_count) AS payment_row_count,
    SUM(claim_count) AS claim_count,
    SUM(excluded_duplicate_payment_row_count) AS excluded_duplicate_payment_row_count,
    SUM(payment_category_review_required_count) AS payment_category_review_required_count,
    SUM(classification_review_required_count) AS classification_review_required_count,
    SUM(note_line_review_required_flag) AS review_required_count
FROM dbo.vw_claims_expense_note;

SELECT
    'Statement of Performance' AS validation_area,
    COUNT(*) AS indicator_count,
    SUM(CASE WHEN performance_status = 'Below target' THEN 1 ELSE 0 END) AS below_target_count,
    SUM(CASE WHEN performance_status = 'Reported' THEN 1 ELSE 0 END) AS reported_count,
    SUM(CASE
            WHEN denominator_review_required_flag = 1
              OR performance_status = 'Review'
            THEN 1
            ELSE 0
        END) AS review_required_count
FROM dbo.vw_statement_of_performance;
GO


/*
    Power BI validation: Data quality, obligations, and reconciliation totals.

    Purpose:
    - validate governance and control KPI cards;
    - compare Power BI DAX measures back to curated SQL summaries;
    - keep expected review controls separate from unexpected issues.
*/

SELECT
    'Data Quality' AS validation_area,
    SUM(check_count) AS check_count,
    SUM(total_failed_or_review_record_count) AS total_review_record_count,
    SUM(expected_review_record_count) AS expected_review_record_count,
    SUM(unexpected_review_record_count) AS unexpected_review_record_count,
    SUM(review_check_count) AS review_check_count,
    SUM(quality_review_required_flag) AS review_required_group_count
FROM dbo.vw_data_quality_summary;

SELECT
    'Reporting Obligations' AS validation_area,
    SUM(obligation_count) AS obligation_count,
    SUM(submitted_count) AS submitted_count,
    SUM(submitted_on_time_count) AS submitted_on_time_count,
    SUM(overdue_count) AS overdue_count,
    SUM(approval_control_issue_count) AS approval_control_issue_count,
    SUM(obligation_review_required_flag) AS review_required_group_count
FROM dbo.vw_reporting_obligation_status;

SELECT
    'Source Reconciliation' AS validation_area,
    COUNT(*) AS reconciliation_category_count,
    SUM(reconciliation_check_count) AS reconciliation_check_count,
    SUM(passed_check_count) AS passed_check_count,
    SUM(review_check_count) AS review_check_count,
    SUM(total_absolute_variance_amount) AS total_absolute_variance_amount,
    SUM(reconciliation_review_required_flag) AS review_required_category_count
FROM dbo.vw_source_reconciliation_summary;
GO



/*
    Power BI validation: FOI and privacy controls.

    Purpose:
    - validate de-identification and small-count suppression controls;
    - confirm suppressed groups do not expose counts or amounts;
    - confirm the FOI-style view does not expose direct identifier columns.
*/

WITH foi_summary AS (
    SELECT
        COUNT(*) AS grouped_row_count,

        SUM(CASE
                WHEN suppression_applied_flag = 1 THEN 1
                ELSE 0
            END) AS suppressed_group_count,

        SUM(CASE
                WHEN suppression_applied_flag = 0 THEN 1
                ELSE 0
            END) AS unsuppressed_group_count,

        SUM(CASE
                WHEN suppression_applied_flag = 1
                 AND (
                        claim_count IS NOT NULL
                     OR lost_time_claim_count IS NOT NULL
                     OR total_days_lost IS NOT NULL
                     OR total_payment_amount IS NOT NULL
                     OR total_recovery_amount IS NOT NULL
                     OR total_gst_amount IS NOT NULL
                     OR total_net_payment_amount IS NOT NULL
                     OR total_claim_cost_amount IS NOT NULL
                     OR claim_classification_review_count IS NOT NULL
                 )
                THEN 1
                ELSE 0
            END) AS suppressed_group_exposure_count
    FROM dbo.vw_foi_extract_deidentified
),
identifier_columns AS (
    SELECT
        COUNT(*) AS exposed_identifier_column_count
    FROM sys.views AS v
    INNER JOIN sys.schemas AS s
        ON v.schema_id = s.schema_id
    INNER JOIN sys.columns AS c
        ON v.object_id = c.object_id
    WHERE s.name = 'dbo'
      AND v.name = 'vw_foi_extract_deidentified'
      AND (
             c.name LIKE '%worker%'
          OR c.name LIKE '%claim_key%'
          OR c.name LIKE '%claim_number%'
          OR c.name LIKE '%payment_key%'
          OR c.name LIKE '%incident_key%'
          OR c.name LIKE '%raw_record%'
          OR c.name LIKE '%source_%id%'
          OR c.name LIKE '%employee%'
      )
)
SELECT
    'FOI and Privacy Controls' AS validation_area,
    f.grouped_row_count,
    f.suppressed_group_count,
    f.unsuppressed_group_count,
    f.suppressed_group_exposure_count,
    i.exposed_identifier_column_count,
    CASE
        WHEN f.grouped_row_count > 0
         AND f.suppressed_group_exposure_count = 0
         AND i.exposed_identifier_column_count = 0
            THEN 'Pass'
        ELSE 'Review'
    END AS privacy_validation_status
FROM foi_summary AS f
CROSS JOIN identifier_columns AS i;
GO



/*
    Power BI validation: Final summary.

    Purpose:
    - provide a compact pass/review summary across major Power BI validation areas;
    - show whether key curated views have rows;
    - surface areas that need caveats or review before presentation.
*/

SELECT
    'Operational Claims' AS validation_area,
    COUNT(*) AS row_count,
    SUM(claim_count) AS primary_total,
    SUM(claim_classification_review_count + incident_classification_review_count)
        AS review_or_caveat_count,
    CASE
        WHEN COUNT(*) > 0 THEN 'Pass'
        ELSE 'Review'
    END AS validation_status
FROM dbo.vw_claims_operational_summary

UNION ALL

SELECT
    'Return to Work',
    COUNT(*),
    SUM(claim_count),
    0,
    CASE
        WHEN COUNT(*) > 0 THEN 'Pass'
        ELSE 'Review'
    END
FROM dbo.vw_return_to_work_summary

UNION ALL

SELECT
    'Claims Financial',
    COUNT(*),
    SUM(claim_cost_amount),
    SUM(payment_review_claim_count + claim_classification_review_count),
    CASE
        WHEN COUNT(*) > 0 THEN 'Pass'
        ELSE 'Review'
    END
FROM dbo.vw_claims_financial_summary

UNION ALL

SELECT
    'Statement of Performance',
    COUNT(*),
    COUNT(*),
    SUM(CASE
            WHEN denominator_review_required_flag = 1
              OR performance_status = 'Review'
            THEN 1
            ELSE 0
        END),
    CASE
        WHEN COUNT(*) > 0 THEN 'Pass'
        ELSE 'Review'
    END
FROM dbo.vw_statement_of_performance

UNION ALL

SELECT
    'Data Quality',
    COUNT(*),
    SUM(total_failed_or_review_record_count),
    SUM(unexpected_review_record_count),
    CASE
        WHEN COUNT(*) > 0
         AND SUM(unexpected_review_record_count) = 0
            THEN 'Pass'
        ELSE 'Review'
    END
FROM dbo.vw_data_quality_summary

UNION ALL

SELECT
    'Reporting Obligations',
    COUNT(*),
    SUM(obligation_count),
    SUM(obligation_review_required_flag),
    CASE
        WHEN COUNT(*) > 0
         AND SUM(obligation_review_required_flag) > 0 THEN 'Pass with caveats'
        WHEN COUNT(*) > 0 THEN 'Pass'
        ELSE 'Review'
    END
FROM dbo.vw_reporting_obligation_status

UNION ALL

SELECT
    'Source Reconciliation',
    COUNT(*),
    SUM(reconciliation_check_count),
    SUM(review_check_count),
    CASE
        WHEN COUNT(*) > 0
         AND SUM(review_check_count) > 0 THEN 'Pass with caveats'
        WHEN COUNT(*) > 0 THEN 'Pass'
        ELSE 'Review'
    END
FROM dbo.vw_source_reconciliation_summary

UNION ALL

SELECT
    'FOI and Privacy Controls',
    COUNT(*),
    COUNT(*),
    SUM(CASE
            WHEN suppression_applied_flag = 1
             AND (
                    claim_count IS NOT NULL
                 OR lost_time_claim_count IS NOT NULL
                 OR total_days_lost IS NOT NULL
                 OR total_payment_amount IS NOT NULL
                 OR total_recovery_amount IS NOT NULL
                 OR total_gst_amount IS NOT NULL
                 OR total_net_payment_amount IS NOT NULL
                 OR total_claim_cost_amount IS NOT NULL
                 OR claim_classification_review_count IS NOT NULL
             )
            THEN 1
            ELSE 0
        END)
        + (
            SELECT
                COUNT(*)
            FROM sys.views AS v
            INNER JOIN sys.schemas AS s
                ON v.schema_id = s.schema_id
            INNER JOIN sys.columns AS c
                ON v.object_id = c.object_id
            WHERE s.name = 'dbo'
              AND v.name = 'vw_foi_extract_deidentified'
              AND (
                     c.name LIKE '%worker%'
                  OR c.name LIKE '%claim_key%'
                  OR c.name LIKE '%claim_number%'
                  OR c.name LIKE '%payment_key%'
                  OR c.name LIKE '%incident_key%'
                  OR c.name LIKE '%raw_record%'
                  OR c.name LIKE '%source_%id%'
                  OR c.name LIKE '%employee%'
              )
        ),
    CASE
        WHEN COUNT(*) > 0
         AND SUM(CASE
                    WHEN suppression_applied_flag = 1
                     AND (
                            claim_count IS NOT NULL
                         OR lost_time_claim_count IS NOT NULL
                         OR total_days_lost IS NOT NULL
                         OR total_payment_amount IS NOT NULL
                         OR total_recovery_amount IS NOT NULL
                         OR total_gst_amount IS NOT NULL
                         OR total_net_payment_amount IS NOT NULL
                         OR total_claim_cost_amount IS NOT NULL
                         OR claim_classification_review_count IS NOT NULL
                     )
                    THEN 1
                    ELSE 0
                 END) = 0
         AND (
            SELECT
                COUNT(*)
            FROM sys.views AS v
            INNER JOIN sys.schemas AS s
                ON v.schema_id = s.schema_id
            INNER JOIN sys.columns AS c
                ON v.object_id = c.object_id
            WHERE s.name = 'dbo'
              AND v.name = 'vw_foi_extract_deidentified'
              AND (
                     c.name LIKE '%worker%'
                  OR c.name LIKE '%claim_key%'
                  OR c.name LIKE '%claim_number%'
                  OR c.name LIKE '%payment_key%'
                  OR c.name LIKE '%incident_key%'
                  OR c.name LIKE '%raw_record%'
                  OR c.name LIKE '%source_%id%'
                  OR c.name LIKE '%employee%'
              )
         ) = 0
            THEN 'Pass'
        ELSE 'Review'
    END
FROM dbo.vw_foi_extract_deidentified;
GO
