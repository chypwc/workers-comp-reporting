USE WorkersCompReporting;
GO

/*
    Claims trend and liability insight working paper.

    Purpose:
    - explore claim volume, cost, days lost, and liability patterns;
    - identify high-cost claim concentration;
    - connect claim trends to actuarial-support liability movement;
    - provide reusable logic for later mart/view design.

    This script is an analysis script, not a permanent reporting object.
    Keep GO out of the main body so @load_batch_id remains available.
*/

DECLARE @reporting_period NVARCHAR(20) = '2025-06';
DECLARE @load_batch_id INT;

SELECT @load_batch_id = MAX(load_batch_id)
FROM dq.load_batch
WHERE reporting_period = @reporting_period;


/*
    Block 1: Claim-level paid cost base.

    Produces one row per claim with paid cost totals attached.
    Duplicate extra payment rows are excluded using
    payment_reconciliation_include_flag.
*/
WITH claim_payment_totals AS (
    SELECT
        claim_key,
        SUM(claim_cost_amount) AS total_claim_cost_amount,
        SUM(payment_amount) AS total_gross_payment_amount,
        SUM(recovery_amount) AS total_recovery_amount,
        SUM(net_payment_amount) AS total_net_payment_amount,
        COUNT(*) AS payment_row_count
    FROM int.claim_payments
    WHERE load_batch_id = @load_batch_id
      AND payment_reconciliation_include_flag = 1
    GROUP BY
        claim_key
)
SELECT
    c.claim_key,
    c.agency_key,
    c.business_unit_key,
    c.workplace_key,
    c.claim_lodgement_date,
    FORMAT(c.claim_lodgement_date, 'yyyy-MM') AS claim_lodgement_month,
    c.claim_type_reporting,
    c.claim_status_reporting,
    c.liability_status_reporting,
    c.injury_type_reporting,
    c.injury_type_group,
    c.lost_time_flag,
    c.days_lost_to_date,

    ISNULL(p.total_claim_cost_amount, 0) AS total_claim_cost_amount,
    ISNULL(p.total_gross_payment_amount, 0) AS total_gross_payment_amount,
    ISNULL(p.total_recovery_amount, 0) AS total_recovery_amount,
    ISNULL(p.total_net_payment_amount, 0) AS total_net_payment_amount,
    ISNULL(p.payment_row_count, 0) AS payment_row_count
FROM int.claims AS c
LEFT JOIN claim_payment_totals AS p
    ON c.claim_key = p.claim_key
WHERE c.load_batch_id = @load_batch_id;


/*
    Block 2: Claim trend by lodgement month.

    Shows whether claim volume, lost-time volume, days lost, and paid claim
    costs are changing across the reporting year.
*/
WITH claim_payment_totals AS (
    SELECT
        claim_key,
        SUM(claim_cost_amount) AS total_claim_cost_amount
    FROM int.claim_payments
    WHERE load_batch_id = @load_batch_id
      AND payment_reconciliation_include_flag = 1
    GROUP BY
        claim_key
),
claim_base AS (
    SELECT
        c.claim_key,
        FORMAT(c.claim_lodgement_date, 'yyyy-MM') AS claim_lodgement_month,
        c.lost_time_flag,
        c.days_lost_to_date,
        ISNULL(p.total_claim_cost_amount, 0) AS total_claim_cost_amount
    FROM int.claims AS c
    LEFT JOIN claim_payment_totals AS p
        ON c.claim_key = p.claim_key
    WHERE c.load_batch_id = @load_batch_id
)
SELECT
    claim_lodgement_month,
    COUNT(*) AS claim_count,
    SUM(CASE WHEN lost_time_flag = 1 THEN 1 ELSE 0 END) AS lost_time_claim_count,
    SUM(days_lost_to_date) AS total_days_lost,
    AVG(CAST(days_lost_to_date AS DECIMAL(18, 2))) AS average_days_lost,
    SUM(total_claim_cost_amount) AS total_claim_cost_amount,
    AVG(total_claim_cost_amount) AS average_claim_cost_amount
FROM claim_base
GROUP BY
    claim_lodgement_month
ORDER BY
    claim_lodgement_month;


/*
    Block 3: Claim trend by agency.

    Uses the staging reference table as the agency lookup because the current
    int layer does not contain a separate agency dimension table yet.
*/
WITH claim_payment_totals AS (
    SELECT
        claim_key,
        SUM(claim_cost_amount) AS total_claim_cost_amount
    FROM int.claim_payments
    WHERE load_batch_id = @load_batch_id
      AND payment_reconciliation_include_flag = 1
    GROUP BY
        claim_key
),
agency_lookup AS (
    SELECT DISTINCT
        agency_key,
        agency_reporting_name
    FROM stg.agencies_workplaces_reference
    WHERE load_batch_id = @load_batch_id
),
claim_base AS (
    SELECT
        c.claim_key,
        c.agency_key,
        c.lost_time_flag,
        c.days_lost_to_date,
        ISNULL(p.total_claim_cost_amount, 0) AS total_claim_cost_amount
    FROM int.claims AS c
    LEFT JOIN claim_payment_totals AS p
        ON c.claim_key = p.claim_key
    WHERE c.load_batch_id = @load_batch_id
)
SELECT
    a.agency_reporting_name,
    COUNT(*) AS claim_count,
    SUM(CASE WHEN c.lost_time_flag = 1 THEN 1 ELSE 0 END) AS lost_time_claim_count,
    SUM(c.days_lost_to_date) AS total_days_lost,
    AVG(CAST(c.days_lost_to_date AS DECIMAL(18, 2))) AS average_days_lost,
    SUM(c.total_claim_cost_amount) AS total_claim_cost_amount,
    AVG(c.total_claim_cost_amount) AS average_claim_cost_amount
FROM claim_base AS c
LEFT JOIN agency_lookup AS a
    ON c.agency_key = a.agency_key
GROUP BY
    a.agency_reporting_name
ORDER BY
    total_claim_cost_amount DESC;


/*
    Block 4: Claim trend by injury type.

    Shows which injury groups and injury types are driving claim volume,
    lost-time claims, days lost, and paid claim costs.
*/
WITH claim_payment_totals AS (
    SELECT
        claim_key,
        SUM(claim_cost_amount) AS total_claim_cost_amount
    FROM int.claim_payments
    WHERE load_batch_id = @load_batch_id
      AND payment_reconciliation_include_flag = 1
    GROUP BY
        claim_key
),
claim_base AS (
    SELECT
        c.claim_key,
        c.injury_type_reporting,
        c.injury_type_group,
        c.lost_time_flag,
        c.days_lost_to_date,
        ISNULL(p.total_claim_cost_amount, 0) AS total_claim_cost_amount
    FROM int.claims AS c
    LEFT JOIN claim_payment_totals AS p
        ON c.claim_key = p.claim_key
    WHERE c.load_batch_id = @load_batch_id
)
SELECT
    injury_type_group,
    injury_type_reporting,
    COUNT(*) AS claim_count,
    SUM(CASE WHEN lost_time_flag = 1 THEN 1 ELSE 0 END) AS lost_time_claim_count,
    SUM(days_lost_to_date) AS total_days_lost,
    AVG(CAST(days_lost_to_date AS DECIMAL(18, 2))) AS average_days_lost,
    SUM(total_claim_cost_amount) AS total_claim_cost_amount,
    AVG(total_claim_cost_amount) AS average_claim_cost_amount
FROM claim_base
GROUP BY
    injury_type_group,
    injury_type_reporting
ORDER BY
    total_claim_cost_amount DESC;


/*
    Block 5: Portfolio claim cost distribution.

    Calculates average, median, and percentile claim costs. The P90 value is
    used as the project high-cost claim threshold.
*/
WITH claim_payment_totals AS (
    SELECT
        claim_key,
        SUM(claim_cost_amount) AS total_claim_cost_amount
    FROM int.claim_payments
    WHERE load_batch_id = @load_batch_id
      AND payment_reconciliation_include_flag = 1
    GROUP BY
        claim_key
),
claim_base AS (
    SELECT
        c.claim_key,
        c.claim_type_reporting,
        c.injury_type_group,
        c.injury_type_reporting,
        ISNULL(p.total_claim_cost_amount, 0) AS total_claim_cost_amount
    FROM int.claims AS c
    LEFT JOIN claim_payment_totals AS p
        ON c.claim_key = p.claim_key
    WHERE c.load_batch_id = @load_batch_id
),
claim_cost_percentiles AS (
    SELECT
        claim_key,
        claim_type_reporting,
        injury_type_group,
        injury_type_reporting,
        total_claim_cost_amount,

        PERCENTILE_CONT(0.50) WITHIN GROUP (
            ORDER BY total_claim_cost_amount
        ) OVER () AS median_claim_cost_amount,

        PERCENTILE_CONT(0.75) WITHIN GROUP (
            ORDER BY total_claim_cost_amount
        ) OVER () AS p75_claim_cost_amount,

        PERCENTILE_CONT(0.90) WITHIN GROUP (
            ORDER BY total_claim_cost_amount
        ) OVER () AS p90_claim_cost_amount,

        PERCENTILE_CONT(0.95) WITHIN GROUP (
            ORDER BY total_claim_cost_amount
        ) OVER () AS p95_claim_cost_amount
    FROM claim_base
)
SELECT
    COUNT(*) AS claim_count,
    SUM(total_claim_cost_amount) AS total_claim_cost_amount,
    AVG(total_claim_cost_amount) AS average_claim_cost_amount,
    MAX(median_claim_cost_amount) AS median_claim_cost_amount,
    MAX(p75_claim_cost_amount) AS p75_claim_cost_amount,
    MAX(p90_claim_cost_amount) AS p90_claim_cost_amount,
    MAX(p95_claim_cost_amount) AS p95_claim_cost_amount,
    SUM(CASE WHEN total_claim_cost_amount >= p90_claim_cost_amount THEN 1 ELSE 0 END) AS high_cost_claim_count_p90,
    SUM(CASE WHEN total_claim_cost_amount >= p95_claim_cost_amount THEN 1 ELSE 0 END) AS high_cost_claim_count_p95
FROM claim_cost_percentiles;


/*
    Block 6: High-cost claims by injury type.

    Applies the P90 high-cost threshold and shows which injury types are
    concentrated in the high-cost claim group.
*/
WITH claim_payment_totals AS (
    SELECT
        claim_key,
        SUM(claim_cost_amount) AS total_claim_cost_amount
    FROM int.claim_payments
    WHERE load_batch_id = @load_batch_id
      AND payment_reconciliation_include_flag = 1
    GROUP BY
        claim_key
),
claim_base AS (
    SELECT
        c.claim_key,
        c.injury_type_group,
        c.injury_type_reporting,
        ISNULL(p.total_claim_cost_amount, 0) AS total_claim_cost_amount
    FROM int.claims AS c
    LEFT JOIN claim_payment_totals AS p
        ON c.claim_key = p.claim_key
    WHERE c.load_batch_id = @load_batch_id
),
claim_cost_threshold AS (
    SELECT
        PERCENTILE_CONT(0.90) WITHIN GROUP (
            ORDER BY total_claim_cost_amount
        ) OVER () AS high_cost_threshold_p90
    FROM claim_base
),
claim_base_with_flag AS (
    SELECT
        c.claim_key,
        c.injury_type_group,
        c.injury_type_reporting,
        c.total_claim_cost_amount,
        MAX(t.high_cost_threshold_p90) AS high_cost_threshold_p90,
        CASE
            WHEN c.total_claim_cost_amount >= MAX(t.high_cost_threshold_p90)
            THEN 1
            ELSE 0
        END AS high_cost_claim_flag
    FROM claim_base AS c
    CROSS JOIN claim_cost_threshold AS t
    GROUP BY
        c.claim_key,
        c.injury_type_group,
        c.injury_type_reporting,
        c.total_claim_cost_amount
)
SELECT
    injury_type_group,
    injury_type_reporting,
    COUNT(*) AS claim_count,
    SUM(high_cost_claim_flag) AS high_cost_claim_count,
    CAST(
        SUM(high_cost_claim_flag) * 1.0 / NULLIF(COUNT(*), 0)
        AS DECIMAL(10, 4)
    ) AS high_cost_claim_rate,
    SUM(total_claim_cost_amount) AS total_claim_cost_amount,
    AVG(total_claim_cost_amount) AS average_claim_cost_amount,
    MAX(high_cost_threshold_p90) AS high_cost_threshold_p90
FROM claim_base_with_flag
GROUP BY
    injury_type_group,
    injury_type_reporting
ORDER BY
    high_cost_claim_count DESC,
    total_claim_cost_amount DESC;


/*
    Block 7: Paid claims by accident year.

    Accident year comes from the incident date, not the claim lodgement date.
    This is closer to insurance and actuarial-style reporting.
*/
WITH claim_payment_totals AS (
    SELECT
        claim_key,
        SUM(claim_cost_amount) AS total_claim_cost_amount
    FROM int.claim_payments
    WHERE load_batch_id = @load_batch_id
      AND payment_reconciliation_include_flag = 1
    GROUP BY
        claim_key
),
claim_base AS (
    SELECT
        c.claim_key,
        YEAR(i.incident_date) AS accident_year,
        c.claim_type_reporting,
        c.injury_type_group,
        c.lost_time_flag,
        c.days_lost_to_date,
        ISNULL(p.total_claim_cost_amount, 0) AS total_claim_cost_amount
    FROM int.claims AS c
    LEFT JOIN int.incidents AS i
        ON c.incident_key = i.incident_key
    LEFT JOIN claim_payment_totals AS p
        ON c.claim_key = p.claim_key
    WHERE c.load_batch_id = @load_batch_id
)
SELECT
    accident_year,
    COUNT(*) AS claim_count,
    SUM(CASE WHEN lost_time_flag = 1 THEN 1 ELSE 0 END) AS lost_time_claim_count,
    SUM(days_lost_to_date) AS total_days_lost,
    SUM(total_claim_cost_amount) AS paid_claims_amount,
    AVG(total_claim_cost_amount) AS average_paid_claim_cost
FROM claim_base
GROUP BY
    accident_year
ORDER BY
    accident_year;


/*
    Block 8: Outstanding liability movement by accident year and component.

    Shows where closing liability and liability movement are concentrated.
    This supports actuarial-support reconciliation and annual-report-style
    financial commentary.
*/
SELECT
    accident_year,
    liability_component_reporting,
    development_year,
    COUNT(*) AS valuation_row_count,

    SUM(paid_claims_amount) AS paid_claims_amount,
    SUM(opening_net_outstanding_liability) AS opening_net_outstanding_liability,
    SUM(closing_net_outstanding_liability) AS closing_net_outstanding_liability,
    SUM(movement_net_outstanding_liability) AS movement_net_outstanding_liability,

    SUM(closing_gross_outstanding_liability) AS closing_gross_outstanding_liability,
    SUM(closing_expected_recoveries) AS closing_expected_recoveries
FROM int.claim_liability_valuation
WHERE load_batch_id = @load_batch_id
GROUP BY
    accident_year,
    liability_component_reporting,
    development_year
ORDER BY
    accident_year,
    liability_component_reporting;


/*
    Block 9: Compact executive insight summary.

    Combines the main claim-cost and liability measures into a small table.
    NULL liability fields in subset rows mean "not applicable", not missing.
*/
WITH claim_payment_totals AS (
    SELECT
        claim_key,
        SUM(claim_cost_amount) AS total_claim_cost_amount
    FROM int.claim_payments
    WHERE load_batch_id = @load_batch_id
      AND payment_reconciliation_include_flag = 1
    GROUP BY
        claim_key
),
claim_base AS (
    SELECT
        c.claim_key,
        c.injury_type_group,
        c.injury_type_reporting,
        c.lost_time_flag,
        c.days_lost_to_date,
        ISNULL(p.total_claim_cost_amount, 0) AS total_claim_cost_amount
    FROM int.claims AS c
    LEFT JOIN claim_payment_totals AS p
        ON c.claim_key = p.claim_key
    WHERE c.load_batch_id = @load_batch_id
),
claim_percentiles AS (
    SELECT
        claim_key,
        total_claim_cost_amount,
        PERCENTILE_CONT(0.90) WITHIN GROUP (
            ORDER BY total_claim_cost_amount
        ) OVER () AS high_cost_threshold_p90
    FROM claim_base
),
claim_base_with_flag AS (
    SELECT
        b.claim_key,
        b.injury_type_group,
        b.injury_type_reporting,
        b.lost_time_flag,
        b.days_lost_to_date,
        b.total_claim_cost_amount,
        p.high_cost_threshold_p90,
        CASE
            WHEN b.total_claim_cost_amount >= p.high_cost_threshold_p90
            THEN 1
            ELSE 0
        END AS high_cost_claim_flag
    FROM claim_base AS b
    INNER JOIN claim_percentiles AS p
        ON b.claim_key = p.claim_key
),
liability_totals AS (
    SELECT
        SUM(closing_net_outstanding_liability) AS closing_net_outstanding_liability,
        SUM(movement_net_outstanding_liability) AS movement_net_outstanding_liability
    FROM int.claim_liability_valuation
    WHERE load_batch_id = @load_batch_id
)
SELECT
    'All claims' AS insight_area,
    COUNT(*) AS claim_count,
    SUM(CASE WHEN lost_time_flag = 1 THEN 1 ELSE 0 END) AS lost_time_claim_count,
    SUM(days_lost_to_date) AS total_days_lost,
    SUM(total_claim_cost_amount) AS total_claim_cost_amount,
    AVG(total_claim_cost_amount) AS average_claim_cost_amount,
    MAX(high_cost_threshold_p90) AS high_cost_threshold_p90,
    SUM(high_cost_claim_flag) AS high_cost_claim_count,
    MAX(l.closing_net_outstanding_liability) AS closing_net_outstanding_liability,
    MAX(l.movement_net_outstanding_liability) AS movement_net_outstanding_liability
FROM claim_base_with_flag
CROSS JOIN liability_totals AS l

UNION ALL

SELECT
    'Psychological injury' AS insight_area,
    COUNT(*) AS claim_count,
    SUM(CASE WHEN lost_time_flag = 1 THEN 1 ELSE 0 END) AS lost_time_claim_count,
    SUM(days_lost_to_date) AS total_days_lost,
    SUM(total_claim_cost_amount) AS total_claim_cost_amount,
    AVG(total_claim_cost_amount) AS average_claim_cost_amount,
    MAX(high_cost_threshold_p90) AS high_cost_threshold_p90,
    SUM(high_cost_claim_flag) AS high_cost_claim_count,
    NULL AS closing_net_outstanding_liability,
    NULL AS movement_net_outstanding_liability
FROM claim_base_with_flag
WHERE injury_type_group = 'Psychological Injury'

UNION ALL

SELECT
    'High-cost claims at P90 threshold' AS insight_area,
    COUNT(*) AS claim_count,
    SUM(CASE WHEN lost_time_flag = 1 THEN 1 ELSE 0 END) AS lost_time_claim_count,
    SUM(days_lost_to_date) AS total_days_lost,
    SUM(total_claim_cost_amount) AS total_claim_cost_amount,
    AVG(total_claim_cost_amount) AS average_claim_cost_amount,
    MAX(high_cost_threshold_p90) AS high_cost_threshold_p90,
    SUM(high_cost_claim_flag) AS high_cost_claim_count,
    NULL AS closing_net_outstanding_liability,
    NULL AS movement_net_outstanding_liability
FROM claim_base_with_flag
WHERE high_cost_claim_flag = 1;


/*
    Block 10: Insight text helper.

    Produces plain-English lines from the latest analysis result. These values
    are hardcoded from the current run, so treat this block as documentation
    support. Day 4 can turn this idea into dynamic mart/view logic if needed.
*/
WITH summary_values AS (
    SELECT
        2000.0 AS total_claim_count,
        25491378.64 AS total_claim_cost_amount,
        409.0 AS psychological_claim_count,
        9024570.37 AS psychological_claim_cost_amount,
        122.0 AS psychological_high_cost_claim_count,
        200.0 AS high_cost_claim_count,
        10836801.51 AS high_cost_claim_cost_amount,
        55989822.09 AS closing_net_outstanding_liability,
        37967221.96 AS movement_net_outstanding_liability
)
SELECT
    'Psychological injury concentration' AS insight_title,
    CONCAT(
        'Psychological injury represents ',
        FORMAT(psychological_claim_count / total_claim_count, 'P1'),
        ' of claims but ',
        FORMAT(psychological_claim_cost_amount / total_claim_cost_amount, 'P1'),
        ' of paid claim cost.'
    ) AS insight_text
FROM summary_values

UNION ALL

SELECT
    'High-cost claim concentration',
    CONCAT(
        'High-cost claims represent ',
        FORMAT(high_cost_claim_count / total_claim_count, 'P1'),
        ' of claims but ',
        FORMAT(high_cost_claim_cost_amount / total_claim_cost_amount, 'P1'),
        ' of paid claim cost.'
    )
FROM summary_values

UNION ALL

SELECT
    'Psychological injury high-cost share',
    CONCAT(
        'Psychological injury accounts for ',
        FORMAT(psychological_high_cost_claim_count / high_cost_claim_count, 'P1'),
        ' of high-cost claims.'
    )
FROM summary_values

UNION ALL

SELECT
    'Outstanding liability position',
    CONCAT(
        'Closing net outstanding liability is $',
        FORMAT(closing_net_outstanding_liability, 'N0'),
        ', with movement in net outstanding liability of $',
        FORMAT(movement_net_outstanding_liability, 'N0'),
        '.'
    )
FROM summary_values;
