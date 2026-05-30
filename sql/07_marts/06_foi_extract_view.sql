USE WorkersCompReporting;
GO

/*
    FOI-style de-identified extract view.

    Purpose:
    - create a controlled example extract for external or FOI-style reporting;
    - use integrated and curated data only, not raw source tables;
    - aggregate claims and payment data to safe reporting groups;
    - remove direct worker, employee, claim, and payment identifiers;
    - apply small-count suppression before exposing counts or related amounts.

    Main sources:
    - int.claims;
    - int.incidents;
    - int.claim_payments;
    - int.reporting_requests.

    Privacy and disclosure controls:
    - do not expose source_worker_id, employee_number, claim_number, source_claim_id,
      source_payment_id, raw_record_id, worker_key, claim_key, payment_key, or incident_key;
    - group by safe dimensions such as reporting period, agency, injury group,
      claim type, and psychological/physical group;
    - suppress grouped claim counts from 1 to 4;
    - suppress related payment amounts when the grouped claim count is suppressed;
    - include flags explaining whether suppression has been applied;
    - keep disclosure caveats visible for stakeholder interpretation.

    Important:
    - this is a demonstration extract, not approval to release data;
    - real FOI or external release would require authorised disclosure review.
*/


CREATE OR ALTER VIEW dbo.vw_foi_extract_deidentified AS
WITH payment_summary AS (
    SELECT
        claim_key,
        SUM(payment_amount) AS total_payment_amount,
        SUM(recovery_amount) AS total_recovery_amount,
        SUM(gst_amount) AS total_gst_amount,
        SUM(net_payment_amount) AS total_net_payment_amount,
        SUM(claim_cost_amount) AS total_claim_cost_amount
    FROM int.claim_payments
    GROUP BY
        claim_key
),
claim_groups AS (
    SELECT
        c.reporting_period,
        c.agency_key,
        c.business_unit_key,

        c.claim_type_group,
        c.claim_status_group,
        c.liability_status_group,
        c.injury_type_group,
        c.psychological_physical_group,

        COUNT(*) AS claim_count,
        SUM(CASE WHEN c.lost_time_flag = 1 THEN 1 ELSE 0 END) AS lost_time_claim_count,
        SUM(ISNULL(c.days_lost_to_date, 0)) AS total_days_lost,

        SUM(ISNULL(p.total_payment_amount, 0)) AS total_payment_amount,
        SUM(ISNULL(p.total_recovery_amount, 0)) AS total_recovery_amount,
        SUM(ISNULL(p.total_gst_amount, 0)) AS total_gst_amount,
        SUM(ISNULL(p.total_net_payment_amount, 0)) AS total_net_payment_amount,
        SUM(ISNULL(p.total_claim_cost_amount, 0)) AS total_claim_cost_amount,

        SUM(CASE
                WHEN c.classification_review_required_flag = 1 THEN 1
                ELSE 0
            END) AS claim_classification_review_count
    FROM int.claims AS c
    LEFT JOIN payment_summary AS p
        ON c.claim_key = p.claim_key
    GROUP BY
        c.reporting_period,
        c.agency_key,
        c.business_unit_key,
        c.claim_type_group,
        c.claim_status_group,
        c.liability_status_group,
        c.injury_type_group,
        c.psychological_physical_group
)
SELECT
    reporting_period,
    agency_key,
    business_unit_key,

    claim_type_group,
    claim_status_group,
    liability_status_group,
    injury_type_group,
    psychological_physical_group,

    CASE
        WHEN claim_count BETWEEN 1 AND 4 THEN NULL
        ELSE claim_count
    END AS claim_count,

    CASE
        WHEN claim_count BETWEEN 1 AND 4 THEN NULL
        ELSE lost_time_claim_count
    END AS lost_time_claim_count,

    CASE
        WHEN claim_count BETWEEN 1 AND 4 THEN NULL
        ELSE total_days_lost
    END AS total_days_lost,

    CASE
        WHEN claim_count BETWEEN 1 AND 4 THEN NULL
        ELSE total_payment_amount
    END AS total_payment_amount,

    CASE
        WHEN claim_count BETWEEN 1 AND 4 THEN NULL
        ELSE total_recovery_amount
    END AS total_recovery_amount,

    CASE
        WHEN claim_count BETWEEN 1 AND 4 THEN NULL
        ELSE total_gst_amount
    END AS total_gst_amount,

    CASE
        WHEN claim_count BETWEEN 1 AND 4 THEN NULL
        ELSE total_net_payment_amount
    END AS total_net_payment_amount,

    CASE
        WHEN claim_count BETWEEN 1 AND 4 THEN NULL
        ELSE total_claim_cost_amount
    END AS total_claim_cost_amount,

    CASE
        WHEN claim_count BETWEEN 1 AND 4 THEN NULL
        ELSE claim_classification_review_count
    END AS claim_classification_review_count,


    CASE
        WHEN claim_count BETWEEN 1 AND 4 THEN 1
        ELSE 0
    END AS suppression_applied_flag,

    CASE
        WHEN claim_count BETWEEN 1 AND 4
            THEN 'Small-count suppression applied because grouped claim count is between 1 and 4.'
        ELSE 'No small-count suppression applied.'
    END AS disclosure_caveat
FROM claim_groups;
GO


/*
    Validate complete FOI suppression.

    Purpose:
    - confirm suppressed rows do not expose counts, days, review counts, or amounts;
    - confirm unsuppressed rows still show claim counts;
    - provide evidence that small-count suppression is working completely.
*/

SELECT
    'vw_foi_extract_deidentified' AS validation_area,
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
        END) AS suppressed_group_exposure_count,

    SUM(CASE
            WHEN suppression_applied_flag = 0
             AND claim_count IS NULL
            THEN 1
            ELSE 0
        END) AS unsuppressed_missing_claim_count
FROM dbo.vw_foi_extract_deidentified;
GO


/*
    Validate FOI extract does not expose direct identifiers.

    Purpose:
    - confirm the de-identified view does not include worker, claim, payment,
      incident, source-system, or raw-record identifiers;
    - provide evidence that the FOI-style extract is aggregated and privacy-aware.
*/

SELECT
    'dbo.vw_foi_extract_deidentified' AS view_name,
    c.name AS exposed_identifier_column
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
ORDER BY
    c.name;
GO




/*
    Final FOI-style extract validation summary.

    Purpose:
    - summarize the main privacy checks for the de-identified extract;
    - confirm small-count suppression and identifier exclusion;
    - provide a compact result for project evidence and documentation.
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
            END) AS suppressed_group_exposure_count,

        SUM(CASE
                WHEN suppression_applied_flag = 0
                 AND claim_count IS NULL
                THEN 1
                ELSE 0
            END) AS unsuppressed_missing_claim_count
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
    'vw_foi_extract_deidentified' AS validation_area,
    f.grouped_row_count,
    f.suppressed_group_count,
    f.unsuppressed_group_count,
    f.suppressed_group_exposure_count,
    f.unsuppressed_missing_claim_count,
    i.exposed_identifier_column_count,

    CASE
        WHEN f.grouped_row_count > 0
         AND f.suppressed_group_exposure_count = 0
         AND f.unsuppressed_missing_claim_count = 0
         AND i.exposed_identifier_column_count = 0
            THEN 'Pass'
        ELSE 'Review'
    END AS foi_extract_validation_status
FROM foi_summary AS f
CROSS JOIN identifier_columns AS i;
GO
