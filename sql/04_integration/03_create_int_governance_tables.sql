USE WorkersCompReporting;
GO

/*
    Conformed reporting requests table.

    Purpose:
    - keeps one row per reporting/data request;
    - supports FOI-style, finance, regulatory, partner, and operational request tracking;
    - standardises request timeliness and disclosure-control flags;
    - prepares controlled request reporting for Power BI and stakeholder summaries.

    Important:
    - request_reference is retained because it is a business-facing request tracking number.
    - no worker, claim, or employee identifiers are included in this table.
*/

IF OBJECT_ID('int.reporting_requests', 'U') IS NOT NULL
    DROP TABLE int.reporting_requests;
GO

CREATE TABLE int.reporting_requests (
    reporting_request_key INT NOT NULL PRIMARY KEY,

    raw_record_id BIGINT NOT NULL,
    load_batch_id INT NULL,

    request_reference NVARCHAR(50) NULL,

    request_received_date DATE NULL,
    request_due_date DATE NULL,
    completed_date DATE NULL,

    request_type_raw NVARCHAR(100) NULL,
    request_type_reporting NVARCHAR(100) NULL,
    request_group NVARCHAR(100) NULL,

    requester_type_raw NVARCHAR(100) NULL,
    business_area_raw NVARCHAR(150) NULL,

    request_status_raw NVARCHAR(100) NULL,
    request_status_reporting NVARCHAR(100) NULL,

    priority_raw NVARCHAR(50) NULL,
    data_required_summary NVARCHAR(500) NULL,

    personal_information_requested_flag BIT NULL,
    disclosure_review_required_flag BIT NULL,
    approved_for_release_flag BIT NULL,

    days_to_due INT NULL,
    days_to_complete INT NULL,

    overdue_flag BIT NOT NULL,
    completed_flag BIT NOT NULL,
    foi_style_request_flag BIT NOT NULL,
    disclosure_control_issue_flag BIT NOT NULL,
    classification_review_required_flag BIT NOT NULL,

    source_system NVARCHAR(200) NULL,
    extract_date DATE NULL,
    reporting_period NVARCHAR(20) NULL,
    source_file_name NVARCHAR(260) NULL,
    loaded_at DATETIME2(0) NULL
);
GO

INSERT INTO int.reporting_requests (
    reporting_request_key,

    raw_record_id,
    load_batch_id,

    request_reference,

    request_received_date,
    request_due_date,
    completed_date,

    request_type_raw,
    request_type_reporting,
    request_group,

    requester_type_raw,
    business_area_raw,

    request_status_raw,
    request_status_reporting,

    priority_raw,
    data_required_summary,

    personal_information_requested_flag,
    disclosure_review_required_flag,
    approved_for_release_flag,

    days_to_due,
    days_to_complete,

    overdue_flag,
    completed_flag,
    foi_style_request_flag,
    disclosure_control_issue_flag,
    classification_review_required_flag,

    source_system,
    extract_date,
    reporting_period,
    source_file_name,
    loaded_at
)
SELECT
    r.reporting_request_key,

    r.raw_record_id,
    r.load_batch_id,

    r.request_reference,

    r.request_received_date,
    r.request_due_date,
    r.completed_date,

    r.request_type_raw,
    rpc.reporting_value AS request_type_reporting,
    rpc.reporting_group AS request_group,


    r.requester_type_raw,
    r.business_area_raw,

    r.request_status_raw,
    r.request_status_raw AS request_status_reporting,

    r.priority_raw,
    r.data_required_summary,

    r.personal_information_requested_flag,
    r.disclosure_review_required_flag,
    r.approved_for_release_flag,

    DATEDIFF(DAY, r.request_received_date, r.request_due_date) AS days_to_due,
    CASE
        WHEN r.completed_date IS NOT NULL
        THEN DATEDIFF(DAY, r.request_received_date, r.completed_date)
        ELSE NULL
    END AS days_to_complete,

    CASE
        WHEN r.request_status_raw = 'Overdue'
          OR (r.completed_date IS NULL AND r.request_due_date < r.extract_date)
        THEN 1
        ELSE 0
    END AS overdue_flag,

    CASE
        WHEN r.completed_date IS NOT NULL
          OR r.request_status_raw = 'Completed'
        THEN 1
        ELSE 0
    END AS completed_flag,

    CASE
        WHEN r.request_type_raw = 'FOI-style'
        THEN 1
        ELSE 0
    END AS foi_style_request_flag,

    CASE
        WHEN (
            r.request_type_raw = 'FOI-style'
            OR r.personal_information_requested_flag = 1
        )
        AND ISNULL(r.disclosure_review_required_flag, 0) = 0
        THEN 1
        ELSE 0
    END AS disclosure_control_issue_flag,

    CASE
        WHEN rpc.reporting_value IS NULL
        OR (
            (r.request_type_raw = 'FOI-style'
            OR r.personal_information_requested_flag = 1)
            AND ISNULL(r.disclosure_review_required_flag, 0) = 0
        )
        THEN 1
        ELSE 0
    END AS classification_review_required_flag,

    r.source_system,
    r.extract_date,
    r.reporting_period,
    r.source_file_name,
    r.loaded_at
FROM stg.reporting_requests AS r
LEFT JOIN map.reporting_privacy_classification_map AS rpc
    ON rpc.source_domain = 'request_type'
   AND rpc.source_value = r.request_type_raw
   AND rpc.active_flag = 1
WHERE r.reporting_request_key IS NOT NULL;
GO


/*
    Validate int.reporting_requests.
*/

SELECT
    'int.reporting_requests row count' AS check_name,
    COUNT(*) AS check_value
FROM int.reporting_requests

UNION ALL

SELECT
    'stg.reporting_requests row count with reporting_request_key',
    COUNT(*)
FROM stg.reporting_requests
WHERE reporting_request_key IS NOT NULL

UNION ALL

SELECT
    'missing request type reporting',
    COUNT(*)
FROM int.reporting_requests
WHERE request_type_reporting IS NULL

UNION ALL

SELECT
    'FOI-style request rows',
    COUNT(*)
FROM int.reporting_requests
WHERE foi_style_request_flag = 1

UNION ALL

SELECT
    'personal information requested rows',
    COUNT(*)
FROM int.reporting_requests
WHERE personal_information_requested_flag = 1

UNION ALL

SELECT
    'disclosure control issue rows',
    COUNT(*)
FROM int.reporting_requests
WHERE disclosure_control_issue_flag = 1

UNION ALL

SELECT
    'classification review required rows',
    COUNT(*)
FROM int.reporting_requests
WHERE classification_review_required_flag = 1

UNION ALL

SELECT
    'negative days to due rows',
    COUNT(*)
FROM int.reporting_requests
WHERE days_to_due < 0

UNION ALL

SELECT
    'completed before received rows',
    COUNT(*)
FROM int.reporting_requests
WHERE days_to_complete < 0;
GO

SELECT
    request_type_raw,
    request_type_reporting,
    request_group,
    request_status_reporting,
    COUNT(*) AS request_count,
    SUM(CAST(personal_information_requested_flag AS INT)) AS personal_information_requested_count,
    SUM(CAST(disclosure_review_required_flag AS INT)) AS disclosure_review_required_count,
    SUM(CAST(approved_for_release_flag AS INT)) AS approved_for_release_count,
    SUM(CAST(disclosure_control_issue_flag AS INT)) AS disclosure_control_issue_count
FROM int.reporting_requests
GROUP BY
    request_type_raw,
    request_type_reporting,
    request_group,
    request_status_reporting
ORDER BY
    request_group,
    request_type_reporting,
    request_status_reporting;
GO



/*
    Conformed reporting obligations table.

    Purpose:
    - keeps one row per reporting obligation;
    - supports financial reporting, regulatory submissions, national body reporting,
      partner reporting, and operational performance reporting;
    - standardises obligation groups, submission status, approval status, and timeliness;
    - prepares obligation monitoring for Power BI and stakeholder reporting.

    Important:
    - source_obligation_id is not carried into the conformed table.
    - reporting_obligation_key is the SQL-created reporting key.
    - obligation_name is retained because it is business-facing.
*/

IF OBJECT_ID('int.reporting_obligations', 'U') IS NOT NULL
    DROP TABLE int.reporting_obligations;
GO

CREATE TABLE int.reporting_obligations (
    reporting_obligation_key INT NOT NULL PRIMARY KEY,

    raw_record_id BIGINT NOT NULL,
    load_batch_id INT NULL,

    obligation_name NVARCHAR(250) NULL,

    obligation_type_raw NVARCHAR(150) NULL,
    obligation_type_reporting NVARCHAR(150) NULL,
    obligation_group NVARCHAR(150) NULL,

    recipient_raw NVARCHAR(150) NULL,
    frequency_raw NVARCHAR(50) NULL,

    reporting_period NVARCHAR(20) NULL,
    due_date DATE NULL,
    submitted_date DATE NULL,

    business_owner_raw NVARCHAR(150) NULL,
    data_owner_raw NVARCHAR(150) NULL,

    approval_required_flag BIT NULL,
    approval_status_raw NVARCHAR(100) NULL,
    approved_flag BIT NULL,

    submission_status_raw NVARCHAR(100) NULL,
    submission_status_reporting NVARCHAR(100) NULL,

    submitted_flag BIT NOT NULL,
    overdue_flag BIT NOT NULL,
    submitted_on_time_flag BIT NULL,
    approval_control_issue_flag BIT NOT NULL,
    classification_review_required_flag BIT NOT NULL,

    days_until_due_from_extract INT NULL,
    days_submitted_before_due INT NULL,

    source_system NVARCHAR(200) NULL,
    extract_date DATE NULL,
    source_file_name NVARCHAR(260) NULL,
    loaded_at DATETIME2(0) NULL
);
GO

INSERT INTO int.reporting_obligations (
    reporting_obligation_key,

    raw_record_id,
    load_batch_id,

    obligation_name,

    obligation_type_raw,
    obligation_type_reporting,
    obligation_group,

    recipient_raw,
    frequency_raw,

    reporting_period,
    due_date,
    submitted_date,

    business_owner_raw,
    data_owner_raw,

    approval_required_flag,
    approval_status_raw,
    approved_flag,

    submission_status_raw,
    submission_status_reporting,

    submitted_flag,
    overdue_flag,
    submitted_on_time_flag,
    approval_control_issue_flag,
    classification_review_required_flag,

    days_until_due_from_extract,
    days_submitted_before_due,

    source_system,
    extract_date,
    source_file_name,
    loaded_at
)
SELECT
    o.reporting_obligation_key,

    o.raw_record_id,
    o.load_batch_id,

    o.obligation_name,

    o.obligation_type_raw,
    o.obligation_type_raw AS obligation_type_reporting,
    CASE
        WHEN o.obligation_type_raw = 'Financial reporting'
            THEN 'Financial Reporting'
        WHEN o.obligation_type_raw IN ('Regulatory submission', 'National body submission')
            THEN 'Regulatory and National Reporting'
        WHEN o.obligation_type_raw = 'Partner report'
            THEN 'Partner Reporting'
        WHEN o.obligation_type_raw = 'Operational performance report'
            THEN 'Operational Performance'
        ELSE 'Other or Review'
    END AS obligation_group,

    o.recipient_raw,
    o.frequency_raw,

    o.reporting_period,
    o.due_date,
    o.submitted_date,

    o.business_owner_raw,
    o.data_owner_raw,

    o.approval_required_flag,
    o.approval_status_raw,
    o.approved_flag,

    o.submission_status_raw,
    o.submission_status_raw AS submission_status_reporting,

    CASE
        WHEN o.submission_status_raw = 'Submitted'
          OR o.submitted_date IS NOT NULL
        THEN 1
        ELSE 0
    END AS submitted_flag,

    CASE
        WHEN o.submission_status_raw = 'Overdue'
          OR (o.submitted_date IS NULL AND o.due_date < o.extract_date)
        THEN 1
        ELSE 0
    END AS overdue_flag,

    CASE
        WHEN o.submitted_date IS NULL THEN NULL
        WHEN o.submitted_date <= o.due_date THEN 1
        ELSE 0
    END AS submitted_on_time_flag,

    CASE
        WHEN ISNULL(o.approval_required_flag, 0) = 1
         AND o.submission_status_raw = 'Submitted'
         AND ISNULL(o.approved_flag, 0) = 0
        THEN 1
        ELSE 0
    END AS approval_control_issue_flag,

    CASE
        WHEN o.obligation_type_raw NOT IN (
            'Financial reporting',
            'Regulatory submission',
            'National body submission',
            'Partner report',
            'Operational performance report'
        )
        OR (
            ISNULL(o.approval_required_flag, 0) = 1
            AND o.submission_status_raw = 'Submitted'
            AND ISNULL(o.approved_flag, 0) = 0
        )
        THEN 1
        ELSE 0
    END AS classification_review_required_flag,

    DATEDIFF(DAY, o.extract_date, o.due_date) AS days_until_due_from_extract,

    CASE
        WHEN o.submitted_date IS NOT NULL
        THEN DATEDIFF(DAY, o.submitted_date, o.due_date)
        ELSE NULL
    END AS days_submitted_before_due,

    o.source_system,
    o.extract_date,
    o.source_file_name,
    o.loaded_at
FROM stg.reporting_obligations AS o
WHERE o.reporting_obligation_key IS NOT NULL;
GO


/*
    Validate int.reporting_obligations.
*/

SELECT
    'int.reporting_obligations row count' AS check_name,
    COUNT(*) AS check_value
FROM int.reporting_obligations

UNION ALL

SELECT
    'stg.reporting_obligations row count with reporting_obligation_key',
    COUNT(*)
FROM stg.reporting_obligations
WHERE reporting_obligation_key IS NOT NULL

UNION ALL

SELECT
    'missing obligation type reporting',
    COUNT(*)
FROM int.reporting_obligations
WHERE obligation_type_reporting IS NULL

UNION ALL

SELECT
    'missing obligation group',
    COUNT(*)
FROM int.reporting_obligations
WHERE obligation_group IS NULL

UNION ALL

SELECT
    'overdue obligations',
    COUNT(*)
FROM int.reporting_obligations
WHERE overdue_flag = 1

UNION ALL

SELECT
    'submitted obligations',
    COUNT(*)
FROM int.reporting_obligations
WHERE submitted_flag = 1

UNION ALL

SELECT
    'submitted on time obligations',
    COUNT(*)
FROM int.reporting_obligations
WHERE submitted_on_time_flag = 1

UNION ALL

SELECT
    'approval control issue rows',
    COUNT(*)
FROM int.reporting_obligations
WHERE approval_control_issue_flag = 1

UNION ALL

SELECT
    'classification review required rows',
    COUNT(*)
FROM int.reporting_obligations
WHERE classification_review_required_flag = 1

UNION ALL

SELECT
    'submitted date before due date rows',
    COUNT(*)
FROM int.reporting_obligations
WHERE days_submitted_before_due > 0;
GO

SELECT
    obligation_type_raw,
    obligation_type_reporting,
    obligation_group,
    submission_status_reporting,
    approval_status_raw,
    COUNT(*) AS obligation_count,
    SUM(CAST(approval_required_flag AS INT)) AS approval_required_count,
    SUM(CAST(approved_flag AS INT)) AS approved_count,
    SUM(CAST(overdue_flag AS INT)) AS overdue_count,
    SUM(CAST(approval_control_issue_flag AS INT)) AS approval_control_issue_count
FROM int.reporting_obligations
GROUP BY
    obligation_type_raw,
    obligation_type_reporting,
    obligation_group,
    submission_status_reporting,
    approval_status_raw
ORDER BY
    obligation_group,
    obligation_type_reporting,
    submission_status_reporting,
    approval_status_raw;
GO



/*
    Conformed conformance assessments table.

    Purpose:
    - keeps one row per assurance/conformance assessment;
    - supports monitoring of claims management, rehabilitation management,
      reporting timeliness, privacy/disclosure, and data quality controls;
    - prepares conformance reporting for Power BI and performance reporting.

    Important:
    - source_assessment_id is not carried into this conformed table.
    - conformance_assessment_key is the SQL-created reporting key.
*/

IF OBJECT_ID('int.conformance_assessments', 'U') IS NOT NULL
    DROP TABLE int.conformance_assessments;
GO

CREATE TABLE int.conformance_assessments (
    conformance_assessment_key INT NOT NULL PRIMARY KEY,
    agency_key INT NULL,

    raw_record_id BIGINT NOT NULL,
    load_batch_id INT NULL,

    financial_year NVARCHAR(20) NULL,
    assessment_period NVARCHAR(50) NULL,

    agency_reporting_name NVARCHAR(250) NULL,

    assessment_type NVARCHAR(150) NULL,
    assessment_group NVARCHAR(150) NULL,
    assessment_date DATE NULL,

    conformance_score DECIMAL(9, 2) NULL,
    target_score DECIMAL(9, 2) NULL,
    score_gap_to_target DECIMAL(9, 2) NULL,

    conformance_rating_raw NVARCHAR(100) NULL,
    conformance_rating_reporting NVARCHAR(100) NULL,

    meets_target_flag BIT NOT NULL,
    below_target_flag BIT NOT NULL,
    classification_review_required_flag BIT NOT NULL,

    assessor_team NVARCHAR(150) NULL,

    source_system NVARCHAR(200) NULL,
    extract_date DATE NULL,
    reporting_period NVARCHAR(20) NULL,
    source_file_name NVARCHAR(260) NULL,
    loaded_at DATETIME2(0) NULL
);
GO

INSERT INTO int.conformance_assessments (
    conformance_assessment_key,
    agency_key,

    raw_record_id,
    load_batch_id,

    financial_year,
    assessment_period,

    agency_reporting_name,

    assessment_type,
    assessment_group,
    assessment_date,

    conformance_score,
    target_score,
    score_gap_to_target,

    conformance_rating_raw,
    conformance_rating_reporting,

    meets_target_flag,
    below_target_flag,
    classification_review_required_flag,

    assessor_team,

    source_system,
    extract_date,
    reporting_period,
    source_file_name,
    loaded_at
)
SELECT
    c.conformance_assessment_key,
    c.agency_key,

    c.raw_record_id,
    c.load_batch_id,

    c.financial_year,
    c.assessment_period,

    c.agency_reporting_name,

    c.assessment_type,
    CASE
        WHEN c.assessment_type IN ('Claims Management', 'Rehabilitation Management')
            THEN 'Claims and Injury Management'
        WHEN c.assessment_type IN ('Privacy and Disclosure', 'Data Quality')
            THEN 'Data Governance and Privacy'
        WHEN c.assessment_type = 'Reporting Timeliness'
            THEN 'Reporting Performance'
        ELSE 'Other or Review'
    END AS assessment_group,
    c.assessment_date,

    c.conformance_score,
    c.target_score,
    c.conformance_score - c.target_score AS score_gap_to_target,

    c.conformance_rating_raw,
    c.conformance_rating_raw AS conformance_rating_reporting,

    CASE
        WHEN c.conformance_score >= c.target_score THEN 1
        ELSE 0
    END AS meets_target_flag,

    CASE
        WHEN c.conformance_score < c.target_score THEN 1
        ELSE 0
    END AS below_target_flag,

    CASE
        WHEN c.assessment_type NOT IN (
            'Claims Management',
            'Rehabilitation Management',
            'Privacy and Disclosure',
            'Data Quality',
            'Reporting Timeliness'
        )
        THEN 1
        ELSE 0
    END AS classification_review_required_flag,

    c.assessor_team,

    c.source_system,
    c.extract_date,
    c.reporting_period,
    c.source_file_name,
    c.loaded_at
FROM stg.conformance_assessments AS c
WHERE c.conformance_assessment_key IS NOT NULL;
GO


/*
    Validate int.conformance_assessments.
*/

SELECT
    'int.conformance_assessments row count' AS check_name,
    COUNT(*) AS check_value
FROM int.conformance_assessments

UNION ALL

SELECT
    'stg.conformance_assessments row count with conformance_assessment_key',
    COUNT(*)
FROM stg.conformance_assessments
WHERE conformance_assessment_key IS NOT NULL

UNION ALL

SELECT
    'missing agency key rows',
    COUNT(*)
FROM int.conformance_assessments
WHERE agency_key IS NULL

UNION ALL

SELECT
    'missing assessment group',
    COUNT(*)
FROM int.conformance_assessments
WHERE assessment_group IS NULL

UNION ALL

SELECT
    'classification review required rows',
    COUNT(*)
FROM int.conformance_assessments
WHERE classification_review_required_flag = 1

UNION ALL

SELECT
    'scores below zero',
    COUNT(*)
FROM int.conformance_assessments
WHERE conformance_score < 0

UNION ALL

SELECT
    'scores above 100',
    COUNT(*)
FROM int.conformance_assessments
WHERE conformance_score > 100

UNION ALL

SELECT
    'target scores below zero',
    COUNT(*)
FROM int.conformance_assessments
WHERE target_score < 0

UNION ALL

SELECT
    'target scores above 100',
    COUNT(*)
FROM int.conformance_assessments
WHERE target_score > 100;
GO

SELECT
    assessment_type,
    assessment_group,
    conformance_rating_reporting,
    COUNT(*) AS assessment_count,
    AVG(conformance_score) AS average_conformance_score,
    AVG(target_score) AS average_target_score,
    SUM(CAST(meets_target_flag AS INT)) AS meets_target_count,
    SUM(CAST(below_target_flag AS INT)) AS below_target_count
FROM int.conformance_assessments
GROUP BY
    assessment_type,
    assessment_group,
    conformance_rating_reporting
ORDER BY
    assessment_group,
    assessment_type,
    conformance_rating_reporting;
GO



/*
    Day 2 governance integration summary.

    Purpose:
    - confirms governance conformed tables have been created;
    - summarizes reporting request, obligation, and conformance review items;
    - supports later Power BI data quality and reporting obligations page.
*/

SELECT
    table_name,
    row_count
FROM (
    SELECT 'int.reporting_requests' AS table_name, COUNT(*) AS row_count
    FROM int.reporting_requests

    UNION ALL

    SELECT 'int.reporting_obligations', COUNT(*)
    FROM int.reporting_obligations

    UNION ALL

    SELECT 'int.conformance_assessments', COUNT(*)
    FROM int.conformance_assessments
) AS row_counts
ORDER BY
    table_name;
GO

SELECT
    review_area,
    review_count
FROM (
    SELECT
        'Reporting requests disclosure control issues' AS review_area,
        COUNT(*) AS review_count
    FROM int.reporting_requests
    WHERE disclosure_control_issue_flag = 1

    UNION ALL

    SELECT
        'Reporting requests classification review required',
        COUNT(*)
    FROM int.reporting_requests
    WHERE classification_review_required_flag = 1

    UNION ALL

    SELECT
        'Reporting obligations overdue',
        COUNT(*)
    FROM int.reporting_obligations
    WHERE overdue_flag = 1

    UNION ALL

    SELECT
        'Reporting obligations approval control issues',
        COUNT(*)
    FROM int.reporting_obligations
    WHERE approval_control_issue_flag = 1

    UNION ALL

    SELECT
        'Conformance assessments below target',
        COUNT(*)
    FROM int.conformance_assessments
    WHERE below_target_flag = 1

    UNION ALL

    SELECT
        'Conformance assessments classification review required',
        COUNT(*)
    FROM int.conformance_assessments
    WHERE classification_review_required_flag = 1
) AS review_summary
ORDER BY
    review_area;
GO

SELECT
    request_group,
    request_status_reporting,
    COUNT(*) AS request_count,
    SUM(CAST(disclosure_control_issue_flag AS INT)) AS disclosure_control_issue_count
FROM int.reporting_requests
GROUP BY
    request_group,
    request_status_reporting
ORDER BY
    request_group,
    request_status_reporting;
GO

SELECT
    obligation_group,
    submission_status_reporting,
    COUNT(*) AS obligation_count,
    SUM(CAST(overdue_flag AS INT)) AS overdue_count,
    SUM(CAST(approval_control_issue_flag AS INT)) AS approval_control_issue_count
FROM int.reporting_obligations
GROUP BY
    obligation_group,
    submission_status_reporting
ORDER BY
    obligation_group,
    submission_status_reporting;
GO

SELECT
    assessment_group,
    conformance_rating_reporting,
    COUNT(*) AS assessment_count,
    AVG(conformance_score) AS average_conformance_score,
    AVG(target_score) AS average_target_score,
    SUM(CAST(meets_target_flag AS INT)) AS meets_target_count,
    SUM(CAST(below_target_flag AS INT)) AS below_target_count
FROM int.conformance_assessments
GROUP BY
    assessment_group,
    conformance_rating_reporting
ORDER BY
    assessment_group,
    conformance_rating_reporting;
GO
