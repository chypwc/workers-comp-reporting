USE WorkersCompReporting;
GO

/*
    FOI-style sample query.

    Purpose:
    - demonstrate how a controlled FOI-style extract would be prepared;
    - use the de-identified and suppressed FOI view only;
    - include request context from int.reporting_requests;
    - avoid raw, staging, worker, claim, payment, incident, and source identifiers.

    Main sources:
    - int.reporting_requests;
    - dbo.vw_foi_extract_deidentified.

    Important:
    - this is a sample portfolio query, not an approval to release data;
    - real FOI or external release would require authorised disclosure review;
    - all row-level identifiers remain excluded;
    - small-count suppression has already been applied in the FOI view.
*/

DECLARE @reporting_period NVARCHAR(20) = '2025-06';
GO


/*
    Sample FOI-style request context.

    Purpose:
    - identify one FOI-style request to demonstrate controlled extract handling;
    - show disclosure review and release approval fields;
    - keep this as request metadata only, not claim-level data.
*/

DECLARE @reporting_period NVARCHAR(20) = '2025-06';

SELECT TOP 1
    reporting_request_key,
    request_reference,
    request_received_date,
    request_due_date,
    completed_date,
    request_type_reporting,
    request_group,
    requester_type_raw,
    business_area_raw,
    request_status_reporting,
    priority_raw,
    data_required_summary,
    personal_information_requested_flag,
    disclosure_review_required_flag,
    approved_for_release_flag,
    disclosure_control_issue_flag,
    classification_review_required_flag
FROM int.reporting_requests
WHERE reporting_period = @reporting_period
  AND foi_style_request_flag = 1
ORDER BY
    disclosure_control_issue_flag DESC,
    request_due_date,
    reporting_request_key;
GO


/*
    Sample FOI-style de-identified extract.

    Purpose:
    - preview an aggregated, de-identified claims extract for the sample request;
    - include suppression flags and caveats so blank values are explainable;
    - avoid direct worker, claim, payment, incident, and raw-record identifiers.
*/

DECLARE @reporting_period NVARCHAR(20) = '2025-06';

SELECT TOP 100
    reporting_period,
    agency_key,
    business_unit_key,
    claim_type_group,
    claim_status_group,
    liability_status_group,
    injury_type_group,
    psychological_physical_group,
    claim_count,
    lost_time_claim_count,
    total_days_lost,
    total_payment_amount,
    total_recovery_amount,
    total_gst_amount,
    total_net_payment_amount,
    total_claim_cost_amount,
    claim_classification_review_count,
    suppression_applied_flag,
    disclosure_caveat
FROM dbo.vw_foi_extract_deidentified
WHERE reporting_period = @reporting_period
ORDER BY
    suppression_applied_flag DESC,
    agency_key,
    business_unit_key,
    injury_type_group,
    psychological_physical_group,
    claim_type_group,
    claim_status_group;
GO


/*
    FOI-style release-control summary.

    Purpose:
    - summarize FOI-style request governance controls;
    - show whether disclosure review or release approval is required;
    - separate technical de-identification from governance approval.
*/

DECLARE @reporting_period NVARCHAR(20) = '2025-06';

SELECT
    request_type_reporting,
    request_group,
    request_status_reporting,
    COUNT(*) AS foi_request_count,

    SUM(CASE
            WHEN personal_information_requested_flag = 1 THEN 1
            ELSE 0
        END) AS personal_information_requested_count,

    SUM(CASE
            WHEN disclosure_review_required_flag = 1 THEN 1
            ELSE 0
        END) AS disclosure_review_required_count,

    SUM(CASE
            WHEN approved_for_release_flag = 1 THEN 1
            ELSE 0
        END) AS approved_for_release_count,

    SUM(CASE
            WHEN disclosure_control_issue_flag = 1 THEN 1
            ELSE 0
        END) AS disclosure_control_issue_count,

    SUM(CASE
            WHEN classification_review_required_flag = 1 THEN 1
            ELSE 0
        END) AS classification_review_required_count
FROM int.reporting_requests
WHERE reporting_period = @reporting_period
  AND foi_style_request_flag = 1
GROUP BY
    request_type_reporting,
    request_group,
    request_status_reporting
ORDER BY
    request_group,
    request_status_reporting;
GO



/*
    FOI-style sample validation summary.

    Purpose:
    - confirm the sample extract has grouped rows;
    - confirm suppressed rows do not expose counts or amounts;
    - confirm direct identifier columns are not exposed;
    - summarize request-level disclosure and classification review issues.
*/

DECLARE @reporting_period NVARCHAR(20) = '2025-06';

WITH extract_summary AS (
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
    WHERE reporting_period = @reporting_period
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
),
request_summary AS (
    SELECT
        COUNT(*) AS foi_request_count,

        SUM(CASE
                WHEN disclosure_control_issue_flag = 1 THEN 1
                ELSE 0
            END) AS disclosure_control_issue_count,

        SUM(CASE
                WHEN classification_review_required_flag = 1 THEN 1
                ELSE 0
            END) AS classification_review_required_count,

        SUM(CASE
                WHEN approved_for_release_flag = 1 THEN 1
                ELSE 0
            END) AS approved_for_release_count
    FROM int.reporting_requests
    WHERE reporting_period = @reporting_period
      AND foi_style_request_flag = 1
)
SELECT
    'FOI sample validation' AS validation_area,
    e.grouped_row_count,
    e.suppressed_group_count,
    e.unsuppressed_group_count,
    e.suppressed_group_exposure_count,
    i.exposed_identifier_column_count,
    r.foi_request_count,
    r.disclosure_control_issue_count,
    r.classification_review_required_count,
    r.approved_for_release_count,

    CASE
        WHEN e.grouped_row_count > 0
         AND e.suppressed_group_exposure_count = 0
         AND i.exposed_identifier_column_count = 0
            THEN 'Technical extract pass'
        ELSE 'Technical extract review'
    END AS technical_extract_status,

    CASE
        WHEN r.disclosure_control_issue_count = 0
         AND r.classification_review_required_count = 0
            THEN 'Release controls clear'
        ELSE 'Release controls require review'
    END AS release_control_status
FROM extract_summary AS e
CROSS JOIN identifier_columns AS i
CROSS JOIN request_summary AS r;
GO


/*
    FOI-style interpretation notes.

    Purpose:
    - provide plain-English notes for the sample FOI extract;
    - explain suppression, de-identification, and release controls;
    - make the sample easier to interpret when exported or demonstrated.
*/

SELECT
    'Small-count suppression' AS note_area,
    'Grouped claim counts from 1 to 4 are suppressed. Related count, days-lost, review-count, and amount fields are also suppressed.' AS note_text

UNION ALL

SELECT
    'De-identification',
    'The extract does not expose worker, employee, claim, payment, incident, raw-record, or source-system identifier columns.'

UNION ALL

SELECT
    'Disclosure review',
    'Technical de-identification does not equal approval to release. FOI-style or personal-information requests still require authorised disclosure review.'

UNION ALL

SELECT
    'Release approval',
    'Rows should only be released where request governance, disclosure review, and release approval requirements are satisfied.'

UNION ALL

SELECT
    'Portfolio caveat',
    'This is a synthetic portfolio demonstration of privacy-aware extract design, not a production FOI decision or legal disclosure assessment.';
GO



/*
    FOI-style approved-release sample extract.

    Purpose:
    - demonstrate the release-ready scenario;
    - only return extract rows when there is at least one approved FOI-style request
      for the reporting period;
    - keep all de-identification and suppression controls from the FOI view.
*/

DECLARE @reporting_period NVARCHAR(20) = '2025-06';

IF EXISTS (
    SELECT 1
    FROM int.reporting_requests
    WHERE reporting_period = @reporting_period
      AND foi_style_request_flag = 1
      AND approved_for_release_flag = 1
      AND disclosure_control_issue_flag = 0
      AND classification_review_required_flag = 0
)
BEGIN
    SELECT
        reporting_period,
        agency_key,
        business_unit_key,
        claim_type_group,
        claim_status_group,
        liability_status_group,
        injury_type_group,
        psychological_physical_group,
        claim_count,
        lost_time_claim_count,
        total_days_lost,
        total_payment_amount,
        total_recovery_amount,
        total_gst_amount,
        total_net_payment_amount,
        total_claim_cost_amount,
        claim_classification_review_count,
        suppression_applied_flag,
        disclosure_caveat
    FROM dbo.vw_foi_extract_deidentified
    WHERE reporting_period = @reporting_period
    ORDER BY
        suppression_applied_flag DESC,
        agency_key,
        business_unit_key,
        injury_type_group,
        psychological_physical_group,
        claim_type_group,
        claim_status_group;
END
ELSE
BEGIN
    SELECT
        'No approved FOI-style request is available for release for this reporting period.' AS release_message,
        @reporting_period AS reporting_period;
END;
GO
