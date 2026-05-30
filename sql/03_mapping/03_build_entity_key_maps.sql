USE WorkersCompReporting;
GO

/*
    Build entity key maps for the current raw load.

    This script assigns SQL-controlled surrogate keys after raw loading and
    before staging/integration.

    Production-style principle:
    - do not truncate existing key maps;
    - reuse existing keys when a source entity has already been seen;
    - insert new keys only for source entities that are not yet mapped.

    The raw source IDs and business-facing numbers remain available for audit,
    but downstream SQL should join through these generated keys wherever
    practical.
*/

DECLARE @reporting_period NVARCHAR(20) = '2025-06';
DECLARE @extract_date DATE = '2025-07-03';
DECLARE @batch_name NVARCHAR(200) = CONCAT(@reporting_period, ' raw extract load');
DECLARE @load_batch_id INT;

SELECT @load_batch_id = MAX(load_batch_id)
FROM dq.load_batch
WHERE batch_name = @batch_name;

IF @load_batch_id IS NULL
BEGIN
    THROW 50001, 'No load batch found for the selected reporting period. Run sql/00_admin/02_assign_raw_load_batch.sql first.', 1;
END;

INSERT INTO map.worker_key_map (
    source_worker_id,
    employee_number,
    worker_surrogate_id,
    first_load_batch_id
)
SELECT
    source_worker_id,
    employee_number,
    worker_surrogate_id,
    @load_batch_id
FROM raw.worker_reference
WHERE raw.worker_reference.load_batch_id = @load_batch_id
  AND NOT EXISTS (
      SELECT 1
      FROM map.worker_key_map AS m
      WHERE m.source_worker_id = raw.worker_reference.source_worker_id
  )
ORDER BY source_worker_id;

INSERT INTO map.agency_key_map (
    agency_source_code,
    agency_reporting_name,
    first_load_batch_id
)
SELECT DISTINCT
    agency_source_code,
    agency_reporting_name,
    @load_batch_id
FROM raw.agencies_workplaces_reference
WHERE raw.agencies_workplaces_reference.load_batch_id = @load_batch_id
  AND NOT EXISTS (
      SELECT 1
      FROM map.agency_key_map AS m
      WHERE m.agency_source_code = raw.agencies_workplaces_reference.agency_source_code
  )
ORDER BY agency_source_code;

INSERT INTO map.business_unit_key_map (
    agency_key,
    agency_source_code,
    business_unit_source_code,
    business_unit_reporting_name,
    first_load_batch_id
)
SELECT DISTINCT
    ak.agency_key,
    r.agency_source_code,
    r.business_unit_source_code,
    r.business_unit_reporting_name,
    @load_batch_id
FROM raw.agencies_workplaces_reference AS r
LEFT JOIN map.agency_key_map AS ak
    ON r.agency_source_code = ak.agency_source_code
WHERE r.load_batch_id = @load_batch_id
  AND NOT EXISTS (
      SELECT 1
      FROM map.business_unit_key_map AS m
      WHERE m.agency_source_code = r.agency_source_code
        AND m.business_unit_source_code = r.business_unit_source_code
  )
ORDER BY
    r.agency_source_code,
    r.business_unit_source_code;

INSERT INTO map.workplace_key_map (
    agency_key,
    business_unit_key,
    agency_source_code,
    business_unit_source_code,
    workplace_source_code,
    workplace_reporting_name,
    first_load_batch_id
)
SELECT DISTINCT
    ak.agency_key,
    buk.business_unit_key,
    r.agency_source_code,
    r.business_unit_source_code,
    r.workplace_source_code,
    r.workplace_reporting_name,
    @load_batch_id
FROM raw.agencies_workplaces_reference AS r
LEFT JOIN map.agency_key_map AS ak
    ON r.agency_source_code = ak.agency_source_code
LEFT JOIN map.business_unit_key_map AS buk
    ON r.agency_source_code = buk.agency_source_code
   AND r.business_unit_source_code = buk.business_unit_source_code
WHERE r.load_batch_id = @load_batch_id
  AND NOT EXISTS (
      SELECT 1
      FROM map.workplace_key_map AS m
      WHERE m.workplace_source_code = r.workplace_source_code
  )
ORDER BY
    r.agency_source_code,
    r.business_unit_source_code,
    r.workplace_source_code;

INSERT INTO map.incident_key_map (
    source_incident_id,
    incident_number,
    worker_key,
    workplace_key,
    first_load_batch_id
)
SELECT
    i.source_incident_id,
    i.incident_number,
    wk.worker_key,
    wpk.workplace_key,
    @load_batch_id
FROM raw.incident_extract AS i
LEFT JOIN map.worker_key_map AS wk
    ON i.source_worker_id = wk.source_worker_id
LEFT JOIN map.workplace_key_map AS wpk
    ON i.workplace_source_code = wpk.workplace_source_code
WHERE i.load_batch_id = @load_batch_id
  AND NOT EXISTS (
      SELECT 1
      FROM map.incident_key_map AS m
      WHERE m.source_incident_id = i.source_incident_id
  )
ORDER BY i.source_incident_id;

INSERT INTO map.claim_key_map (
    source_claim_id,
    claim_number,
    incident_key,
    worker_key,
    workplace_key,
    first_load_batch_id
)
SELECT
    c.source_claim_id,
    c.claim_number,
    ik.incident_key,
    wk.worker_key,
    wpk.workplace_key,
    @load_batch_id
FROM raw.claims_extract AS c
LEFT JOIN map.incident_key_map AS ik
    ON c.source_incident_id = ik.source_incident_id
LEFT JOIN map.worker_key_map AS wk
    ON c.source_worker_id = wk.source_worker_id
LEFT JOIN map.workplace_key_map AS wpk
    ON c.workplace_source_code = wpk.workplace_source_code
WHERE c.load_batch_id = @load_batch_id
  AND NOT EXISTS (
      SELECT 1
      FROM map.claim_key_map AS m
      WHERE m.source_claim_id = c.source_claim_id
  )
ORDER BY c.source_claim_id;

INSERT INTO map.claim_status_history_key_map (
    raw_status_history_record_id,
    source_claim_status_history_id,
    claim_key,
    first_load_batch_id
)
SELECT
    h.raw_record_id,
    h.source_claim_status_history_id,
    ck.claim_key,
    @load_batch_id
FROM raw.claim_status_history AS h
LEFT JOIN map.claim_key_map AS ck
    ON h.source_claim_id = ck.source_claim_id
WHERE h.load_batch_id = @load_batch_id
  AND NOT EXISTS (
      SELECT 1
      FROM map.claim_status_history_key_map AS m
      WHERE m.raw_status_history_record_id = h.raw_record_id
  )
ORDER BY
    h.source_claim_id,
    h.status_effective_date,
    h.raw_record_id;

INSERT INTO map.injury_management_case_key_map (
    source_case_id,
    case_number,
    incident_key,
    claim_key,
    worker_key,
    workplace_key,
    first_load_batch_id
)
SELECT
    im.source_case_id,
    im.case_number,
    ik.incident_key,
    ck.claim_key,
    wk.worker_key,
    wpk.workplace_key,
    @load_batch_id
FROM raw.injury_management_cases AS im
LEFT JOIN map.incident_key_map AS ik
    ON im.source_incident_id = ik.source_incident_id
LEFT JOIN map.claim_key_map AS ck
    ON im.source_claim_id = ck.source_claim_id
LEFT JOIN map.worker_key_map AS wk
    ON im.source_worker_id = wk.source_worker_id
LEFT JOIN map.workplace_key_map AS wpk
    ON im.workplace_source_code = wpk.workplace_source_code
WHERE im.load_batch_id = @load_batch_id
  AND NOT EXISTS (
      SELECT 1
      FROM map.injury_management_case_key_map AS m
      WHERE m.source_case_id = im.source_case_id
  )
ORDER BY im.source_case_id;

INSERT INTO map.payment_key_map (
    raw_payment_record_id,
    source_payment_id,
    claim_key,
    worker_key,
    workplace_key,
    first_load_batch_id
)
SELECT
    p.raw_record_id,
    p.source_payment_id,
    ck.claim_key,
    wk.worker_key,
    wpk.workplace_key,
    @load_batch_id
FROM raw.claim_payments AS p
LEFT JOIN map.claim_key_map AS ck
    ON p.source_claim_id = ck.source_claim_id
LEFT JOIN map.worker_key_map AS wk
    ON p.source_worker_id = wk.source_worker_id
LEFT JOIN map.workplace_key_map AS wpk
    ON p.workplace_source_code = wpk.workplace_source_code
WHERE p.load_batch_id = @load_batch_id
  AND NOT EXISTS (
      SELECT 1
      FROM map.payment_key_map AS m
      WHERE m.raw_payment_record_id = p.raw_record_id
  )
ORDER BY
    p.raw_record_id;

INSERT INTO map.ledger_key_map (
    source_gl_id,
    journal_id,
    first_load_batch_id
)
SELECT
    source_gl_id,
    journal_id,
    @load_batch_id
FROM raw.general_ledger
WHERE raw.general_ledger.load_batch_id = @load_batch_id
  AND NOT EXISTS (
      SELECT 1
      FROM map.ledger_key_map AS m
      WHERE m.source_gl_id = raw.general_ledger.source_gl_id
  )
ORDER BY source_gl_id;

INSERT INTO map.investment_income_key_map (
    source_investment_id,
    first_load_batch_id
)
SELECT
    source_investment_id,
    @load_batch_id
FROM raw.investment_income
WHERE raw.investment_income.load_batch_id = @load_batch_id
  AND NOT EXISTS (
      SELECT 1
      FROM map.investment_income_key_map AS m
      WHERE m.source_investment_id = raw.investment_income.source_investment_id
  )
ORDER BY source_investment_id;

INSERT INTO map.budget_key_map (
    source_budget_id,
    first_load_batch_id
)
SELECT
    source_budget_id,
    @load_batch_id
FROM raw.budget_extract
WHERE raw.budget_extract.load_batch_id = @load_batch_id
  AND NOT EXISTS (
      SELECT 1
      FROM map.budget_key_map AS m
      WHERE m.source_budget_id = raw.budget_extract.source_budget_id
  )
ORDER BY source_budget_id;

INSERT INTO map.valuation_key_map (
    source_valuation_id,
    first_load_batch_id
)
SELECT
    source_valuation_id,
    @load_batch_id
FROM raw.claim_liability_valuation
WHERE raw.claim_liability_valuation.load_batch_id = @load_batch_id
  AND NOT EXISTS (
      SELECT 1
      FROM map.valuation_key_map AS m
      WHERE m.source_valuation_id = raw.claim_liability_valuation.source_valuation_id
  )
ORDER BY source_valuation_id;

INSERT INTO map.conformance_assessment_key_map (
    source_assessment_id,
    agency_key,
    first_load_batch_id
)
SELECT
    ca.source_assessment_id,
    ak.agency_key,
    @load_batch_id
FROM raw.conformance_assessments AS ca
LEFT JOIN map.agency_key_map AS ak
    ON ca.agency_source_code = ak.agency_source_code
WHERE ca.load_batch_id = @load_batch_id
  AND NOT EXISTS (
      SELECT 1
      FROM map.conformance_assessment_key_map AS m
      WHERE m.source_assessment_id = ca.source_assessment_id
  )
ORDER BY ca.source_assessment_id;

INSERT INTO map.reporting_request_key_map (
    source_request_id,
    request_reference,
    first_load_batch_id
)
SELECT
    source_request_id,
    request_reference,
    @load_batch_id
FROM raw.reporting_requests
WHERE raw.reporting_requests.load_batch_id = @load_batch_id
  AND NOT EXISTS (
      SELECT 1
      FROM map.reporting_request_key_map AS m
      WHERE m.source_request_id = raw.reporting_requests.source_request_id
  )
ORDER BY source_request_id;

INSERT INTO map.reporting_obligation_key_map (
    source_obligation_id,
    first_load_batch_id
)
SELECT
    source_obligation_id,
    @load_batch_id
FROM raw.reporting_obligations
WHERE raw.reporting_obligations.load_batch_id = @load_batch_id
  AND NOT EXISTS (
      SELECT 1
      FROM map.reporting_obligation_key_map AS m
      WHERE m.source_obligation_id = raw.reporting_obligations.source_obligation_id
  )
ORDER BY source_obligation_id;

SELECT 'map.worker_key_map' AS table_name, COUNT(*) AS row_count FROM map.worker_key_map
UNION ALL SELECT 'map.agency_key_map', COUNT(*) FROM map.agency_key_map
UNION ALL SELECT 'map.business_unit_key_map', COUNT(*) FROM map.business_unit_key_map
UNION ALL SELECT 'map.workplace_key_map', COUNT(*) FROM map.workplace_key_map
UNION ALL SELECT 'map.incident_key_map', COUNT(*) FROM map.incident_key_map
UNION ALL SELECT 'map.claim_key_map', COUNT(*) FROM map.claim_key_map
UNION ALL SELECT 'map.claim_status_history_key_map', COUNT(*) FROM map.claim_status_history_key_map
UNION ALL SELECT 'map.injury_management_case_key_map', COUNT(*) FROM map.injury_management_case_key_map
UNION ALL SELECT 'map.payment_key_map', COUNT(*) FROM map.payment_key_map
UNION ALL SELECT 'map.ledger_key_map', COUNT(*) FROM map.ledger_key_map
UNION ALL SELECT 'map.investment_income_key_map', COUNT(*) FROM map.investment_income_key_map
UNION ALL SELECT 'map.budget_key_map', COUNT(*) FROM map.budget_key_map
UNION ALL SELECT 'map.valuation_key_map', COUNT(*) FROM map.valuation_key_map
UNION ALL SELECT 'map.conformance_assessment_key_map', COUNT(*) FROM map.conformance_assessment_key_map
UNION ALL SELECT 'map.reporting_request_key_map', COUNT(*) FROM map.reporting_request_key_map
UNION ALL SELECT 'map.reporting_obligation_key_map', COUNT(*) FROM map.reporting_obligation_key_map;

SELECT
    'incident records missing generated worker/workplace key' AS check_name,
    COUNT(*) AS issue_count
FROM map.incident_key_map
WHERE worker_key IS NULL
   OR workplace_key IS NULL
UNION ALL
SELECT
    'claim records missing generated incident/worker/workplace key',
    COUNT(*)
FROM map.claim_key_map
WHERE incident_key IS NULL
   OR worker_key IS NULL
   OR workplace_key IS NULL
UNION ALL
SELECT
    'payment records missing generated claim/worker/workplace key',
    COUNT(*)
FROM map.payment_key_map
WHERE claim_key IS NULL
   OR worker_key IS NULL
   OR workplace_key IS NULL;
GO
