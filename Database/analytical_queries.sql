
-- BLOCK 1: DATASET OVERVIEW

-- Query 1: Row, encounter, and patient counts
SELECT
  COUNT(*) AS total_rows,
  COUNT(DISTINCT encounter_id) AS unique_encounters,
  COUNT(DISTINCT patient_nbr) AS unique_patients,
  ROUND(COUNT(*) / COUNT(DISTINCT encounter_id), 2) AS avg_rows_per_encounter,
  MAX(row_cnt) AS max_rows_per_encounter
FROM (
  SELECT
    encounter_id,
    patient_nbr,
    COUNT(*) OVER (PARTITION BY encounter_id) AS row_cnt
  FROM `healthcare-501522.heathcare_readmission.v_hpr_clean`
);

-- ============================================================


-- Query 2: Column inventory and data types
SELECT
  ordinal_position,
  column_name,
  data_type,
  is_nullable
FROM `healthcare-501522.heathcare_readmission.INFORMATION_SCHEMA.COLUMNS`
WHERE table_name = 'hpr'
ORDER BY ordinal_position;

-- ============================================================

-- Query 3: Duplicate check — inconsistent readmitted within encounter
SELECT
  encounter_id,
  COUNT(DISTINCT readmitted) AS distinct_readmit_values,
  STRING_AGG(DISTINCT readmitted, ', ' ORDER BY readmitted) AS readmit_values
FROM `healthcare-501522.heathcare_readmission.v_hpr_clean`
GROUP BY encounter_id
HAVING COUNT(DISTINCT readmitted) > 1
ORDER BY encounter_id;

-- ============================================================


-- Query 4: Patient revisit rate
WITH patient_encounters AS (
  SELECT
    patient_nbr,
    COUNT(DISTINCT encounter_id) AS encounter_count
  FROM `healthcare-501522.heathcare_readmission.v_hpr_clean`
  GROUP BY patient_nbr
)
SELECT
  CASE
    WHEN encounter_count = 1 THEN '1 encounter'
    WHEN encounter_count = 2 THEN '2 encounters'
    WHEN encounter_count BETWEEN 3 AND 5 THEN '3-5 encounters'
    ELSE '6+ encounters'
  END AS visit_bucket,
  COUNT(*) AS patient_count,
  ROUND(COUNT(*) / SUM(COUNT(*)) OVER () * 100, 2) AS pct_of_patients
FROM patient_encounters
GROUP BY visit_bucket
ORDER BY
  CASE visit_bucket
    WHEN '1 encounter' THEN 1
    WHEN '2 encounters' THEN 2
    WHEN '3-5 encounters' THEN 3
    ELSE 4
  END;

-- ============================================================


-- Query 5: Medication check — rows per encounter distribution
WITH encounter_row_counts AS (
  SELECT
    encounter_id,
    COUNT(*) AS rows_per_encounter
  FROM `healthcare-501522.heathcare_readmission.v_hpr_clean`
  GROUP BY encounter_id
)
SELECT
  rows_per_encounter,
  COUNT(*) AS encounter_count,
  ROUND(COUNT(*) / SUM(COUNT(*)) OVER () * 100, 2) AS pct_of_encounters
FROM encounter_row_counts
GROUP BY rows_per_encounter
ORDER BY rows_per_encounter;

-- ############################################################


-- BLOCK 2: DATA QUALITY AUDIT

-- Query 6: Missing value audit on RAW table
SELECT 'race' AS column_name,
  COUNTIF(race = '?') AS question_mark_count,
  ROUND(COUNTIF(race = '?') / COUNT(*) * 100, 2) AS question_mark_pct,
  0 AS none_count, 0 AS empty_count
FROM `healthcare-501522.heathcare_readmission.hpr`

UNION ALL SELECT 'gender',
  COUNTIF(gender IN ('?', 'Unknown/Invalid')),
  ROUND(COUNTIF(gender IN ('?', 'Unknown/Invalid')) / COUNT(*) * 100, 2), 0, 0
FROM `healthcare-501522.heathcare_readmission.hpr`

UNION ALL SELECT 'weight',
  COUNTIF(weight = '?'),
  ROUND(COUNTIF(weight = '?') / COUNT(*) * 100, 2), 0, 0
FROM `healthcare-501522.heathcare_readmission.hpr`

UNION ALL SELECT 'payer_code',
  COUNTIF(payer_code = '?'),
  ROUND(COUNTIF(payer_code = '?') / COUNT(*) * 100, 2), 0, 0
FROM `healthcare-501522.heathcare_readmission.hpr`

UNION ALL SELECT 'medical_specialty',
  COUNTIF(medical_specialty = '?'),
  ROUND(COUNTIF(medical_specialty = '?') / COUNT(*) * 100, 2), 0, 0
FROM `healthcare-501522.heathcare_readmission.hpr`

UNION ALL SELECT 'primary_diagnosis_code',
  COUNTIF(primary_diagnosis_code = '?'),
  ROUND(COUNTIF(primary_diagnosis_code = '?') / COUNT(*) * 100, 2), 0, 0
FROM `healthcare-501522.heathcare_readmission.hpr`

UNION ALL SELECT 'other_diagnosis_codes',
  COUNTIF(other_diagnosis_codes LIKE '%?%'),
  ROUND(COUNTIF(other_diagnosis_codes LIKE '%?%') / COUNT(*) * 100, 2), 0, 0
FROM `healthcare-501522.heathcare_readmission.hpr`

UNION ALL SELECT 'max_glu_serum',
  0, 0,
  COUNTIF(max_glu_serum = 'None'),
  ROUND(COUNTIF(max_glu_serum = 'None') / COUNT(*) * 100, 2)
FROM `healthcare-501522.heathcare_readmission.hpr`

UNION ALL SELECT 'A1Cresult',
  0, 0,
  COUNTIF(A1Cresult = 'None'),
  ROUND(COUNTIF(A1Cresult = 'None') / COUNT(*) * 100, 2)
FROM `healthcare-501522.heathcare_readmission.hpr`

UNION ALL SELECT 'ndc_code',
  0, 0, 0,
  COUNTIF(TRIM(ndc_code) = '')
FROM `healthcare-501522.heathcare_readmission.hpr`

ORDER BY question_mark_pct DESC, none_count DESC;

-- ============================================================


-- Query 7: Categorical cardinality on cleaned view
SELECT 'race' AS column_name, COUNT(DISTINCT race) AS distinct_values
FROM `healthcare-501522.heathcare_readmission.v_hpr_clean`
UNION ALL SELECT 'gender', COUNT(DISTINCT gender)
FROM `healthcare-501522.heathcare_readmission.v_hpr_clean`
UNION ALL SELECT 'age', COUNT(DISTINCT age)
FROM `healthcare-501522.heathcare_readmission.v_hpr_clean`
UNION ALL SELECT 'weight', COUNT(DISTINCT weight)
FROM `healthcare-501522.heathcare_readmission.v_hpr_clean`
UNION ALL SELECT 'payer_code', COUNT(DISTINCT payer_code)
FROM `healthcare-501522.heathcare_readmission.v_hpr_clean`
UNION ALL SELECT 'medical_specialty', COUNT(DISTINCT medical_specialty)
FROM `healthcare-501522.heathcare_readmission.v_hpr_clean`
UNION ALL SELECT 'change', COUNT(DISTINCT change)
FROM `healthcare-501522.heathcare_readmission.v_hpr_clean`
UNION ALL SELECT 'readmitted', COUNT(DISTINCT readmitted)
FROM `healthcare-501522.heathcare_readmission.v_hpr_clean`
UNION ALL SELECT 'max_glu_serum', COUNT(DISTINCT max_glu_serum)
FROM `healthcare-501522.heathcare_readmission.v_hpr_clean`
UNION ALL SELECT 'A1Cresult', COUNT(DISTINCT A1Cresult)
FROM `healthcare-501522.heathcare_readmission.v_hpr_clean`;

-- ============================================================


-- Query 8: Numeric range check with outlier flags
WITH encounters AS (
  SELECT * EXCEPT(rn)
  FROM (
    SELECT *, ROW_NUMBER() OVER (PARTITION BY encounter_id ORDER BY ndc_code) AS rn
    FROM `healthcare-501522.heathcare_readmission.v_hpr_clean`
  )
  WHERE rn = 1
)
SELECT
  'time_in_hospital' AS metric,
  MIN(time_in_hospital) AS min_val,
  MAX(time_in_hospital) AS max_val,
  ROUND(AVG(time_in_hospital), 2) AS avg_val,
  ROUND(STDDEV(time_in_hospital), 2) AS stddev_val,
  COUNTIF(time_in_hospital > 14) AS outlier_count
FROM encounters

UNION ALL
SELECT 'number_outpatient',
  MIN(number_outpatient), MAX(number_outpatient),
  ROUND(AVG(number_outpatient), 2), ROUND(STDDEV(number_outpatient), 2),
  COUNTIF(number_outpatient > 20)
FROM encounters

UNION ALL
SELECT 'number_inpatient',
  MIN(number_inpatient), MAX(number_inpatient),
  ROUND(AVG(number_inpatient), 2), ROUND(STDDEV(number_inpatient), 2),
  COUNTIF(number_inpatient > 10)
FROM encounters

UNION ALL
SELECT 'number_emergency',
  MIN(number_emergency), MAX(number_emergency),
  ROUND(AVG(number_emergency), 2), ROUND(STDDEV(number_emergency), 2),
  COUNTIF(number_emergency > 20)
FROM encounters

UNION ALL
SELECT 'num_lab_procedures',
  MIN(num_lab_procedures), MAX(num_lab_procedures),
  ROUND(AVG(num_lab_procedures), 2), ROUND(STDDEV(num_lab_procedures), 2),
  COUNTIF(num_lab_procedures > 100)
FROM encounters

UNION ALL
SELECT 'number_diagnoses',
  MIN(number_diagnoses), MAX(number_diagnoses),
  ROUND(AVG(number_diagnoses), 2), ROUND(STDDEV(number_diagnoses), 2),
  COUNTIF(number_diagnoses > 15)
FROM encounters

UNION ALL
SELECT 'num_medications',
  MIN(num_medications), MAX(num_medications),
  ROUND(AVG(num_medications), 2), ROUND(STDDEV(num_medications), 2),
  COUNTIF(num_medications > 50)
FROM encounters

UNION ALL
SELECT 'num_procedures',
  MIN(num_procedures), MAX(num_procedures),
  ROUND(AVG(num_procedures), 2), ROUND(STDDEV(num_procedures), 2),
  COUNTIF(num_procedures > 20)
FROM encounters;


-- ============================================================


-- Query 9: Invalid / unexpected value scan

SELECT 'gender' AS column_name, gender AS value, COUNT(*) AS row_count
FROM `healthcare-501522.heathcare_readmission.v_hpr_clean`
GROUP BY gender

UNION ALL
SELECT 'readmitted', readmitted, COUNT(*)
FROM `healthcare-501522.heathcare_readmission.v_hpr_clean`
GROUP BY readmitted

UNION ALL
SELECT 'max_glu_serum', max_glu_serum, COUNT(*)
FROM `healthcare-501522.heathcare_readmission.v_hpr_clean`
GROUP BY max_glu_serum

UNION ALL
SELECT 'A1Cresult', A1Cresult, COUNT(*)
FROM `healthcare-501522.heathcare_readmission.v_hpr_clean`
GROUP BY A1Cresult

ORDER BY column_name, row_count DESC;

-- ============================================================


-- Query 10: Consistency check — num_medications vs ndc_code
SELECT
  CASE
    WHEN num_medications = 0 AND ndc_code IS NOT NULL THEN 'meds=0 but ndc populated'
    WHEN num_medications > 0 AND ndc_code IS NULL THEN 'meds>0 but ndc empty'
    WHEN num_medications = 0 AND ndc_code IS NULL THEN 'meds=0 and ndc empty (consistent)'
    ELSE 'meds>0 and ndc populated (consistent)'
  END AS consistency_flag,
  COUNT(*) AS row_count,
  ROUND(COUNT(*) / SUM(COUNT(*)) OVER () * 100, 2) AS pct
FROM `healthcare-501522.heathcare_readmission.v_hpr_clean`
GROUP BY consistency_flag
ORDER BY row_count DESC;

-- ============================================================

-- Query 11: Primary diagnosis patterns
WITH encounters AS (
  SELECT * EXCEPT(rn)
  FROM (
    SELECT *, ROW_NUMBER() OVER (PARTITION BY encounter_id ORDER BY ndc_code) AS rn
    FROM `healthcare-501522.heathcare_readmission.v_hpr_clean`
  )
  WHERE rn = 1
),
top_dx AS (
  SELECT
    primary_diagnosis_code,
    COUNT(*) AS encounter_count,
    ROUND(COUNT(*) / SUM(COUNT(*)) OVER () * 100, 2) AS pct
  FROM encounters
  WHERE primary_diagnosis_code != 'Unknown'
  GROUP BY primary_diagnosis_code
  ORDER BY encounter_count DESC
  LIMIT 20
)
SELECT * FROM top_dx

UNION ALL

SELECT
  '--- SUMMARY: diabetes primary dx (250*) ---' AS primary_diagnosis_code,
  COUNTIF(STARTS_WITH(primary_diagnosis_code, '250')) AS encounter_count,
  ROUND(COUNTIF(STARTS_WITH(primary_diagnosis_code, '250')) / COUNT(*) * 100, 2) AS pct
FROM encounters;


-- ############################################################

-- BLOCK 3: UNIVARIATE EDA

-- Query 12: Readmission distribution
WITH encounters AS (
  SELECT * EXCEPT(rn)
  FROM (
    SELECT *, ROW_NUMBER() OVER (PARTITION BY encounter_id ORDER BY ndc_code) AS rn
    FROM `healthcare-501522.heathcare_readmission.v_hpr_clean`
  )
  WHERE rn = 1
)
SELECT
  readmitted,
  COUNT(*) AS encounter_count,
  ROUND(COUNT(*) / SUM(COUNT(*)) OVER () * 100, 2) AS pct
FROM encounters
GROUP BY readmitted
ORDER BY encounter_count DESC;

-- ============================================================


-- Query 13: Demographics distribution — race, gender, age
WITH encounters AS (
  SELECT * EXCEPT(rn)
  FROM (
    SELECT *, ROW_NUMBER() OVER (PARTITION BY encounter_id ORDER BY ndc_code) AS rn
    FROM `healthcare-501522.heathcare_readmission.v_hpr_clean`
  )
  WHERE rn = 1
)
SELECT 'race' AS dimension, race AS category, COUNT(*) AS encounter_count,
  ROUND(COUNT(*) / SUM(COUNT(*)) OVER (PARTITION BY 'race') * 100, 2) AS pct
FROM encounters
GROUP BY race

UNION ALL
SELECT 'gender', gender, COUNT(*),
  ROUND(COUNT(*) / SUM(COUNT(*)) OVER (PARTITION BY 'gender') * 100, 2)
FROM encounters
GROUP BY gender

UNION ALL
SELECT 'age', age, COUNT(*),
  ROUND(COUNT(*) / SUM(COUNT(*)) OVER (PARTITION BY 'age') * 100, 2)
FROM encounters
GROUP BY age

ORDER BY dimension, encounter_count DESC;

-- ============================================================


-- Query 14: Length of stay
WITH encounters AS (
  SELECT * EXCEPT(rn)
  FROM (
    SELECT *, ROW_NUMBER() OVER (PARTITION BY encounter_id ORDER BY ndc_code) AS rn
    FROM `healthcare-501522.heathcare_readmission.v_hpr_clean`
  )
  WHERE rn = 1
)
SELECT
  time_in_hospital AS days_in_hospital,
  COUNT(*) AS encounter_count,
  ROUND(COUNT(*) / SUM(COUNT(*)) OVER () * 100, 2) AS pct
FROM encounters
GROUP BY time_in_hospital
ORDER BY time_in_hospital;

-- ============================================================


-- Query 15: Prior utilization distribution
WITH encounters AS (
  SELECT * EXCEPT(rn)
  FROM (
    SELECT *, ROW_NUMBER() OVER (PARTITION BY encounter_id ORDER BY ndc_code) AS rn
    FROM `healthcare-501522.heathcare_readmission.v_hpr_clean`
  )
  WHERE rn = 1
)
SELECT
  'outpatient' AS visit_type,
  MIN(number_outpatient) AS min_visits,
  MAX(number_outpatient) AS max_visits,
  ROUND(AVG(number_outpatient), 2) AS avg_visits,
  COUNTIF(number_outpatient > 0) AS encounters_with_prior_visit,
  ROUND(COUNTIF(number_outpatient > 0) / COUNT(*) * 100, 2) AS pct_with_prior_visit
FROM encounters

UNION ALL
SELECT 'inpatient',
  MIN(number_inpatient), MAX(number_inpatient),
  ROUND(AVG(number_inpatient), 2),
  COUNTIF(number_inpatient > 0),
  ROUND(COUNTIF(number_inpatient > 0) / COUNT(*) * 100, 2)
FROM encounters

UNION ALL
SELECT 'emergency',
  MIN(number_emergency), MAX(number_emergency),
  ROUND(AVG(number_emergency), 2),
  COUNTIF(number_emergency > 0),
  ROUND(COUNTIF(number_emergency > 0) / COUNT(*) * 100, 2)
FROM encounters;


-- ============================================================


-- Query 16: Lab test availability
WITH encounters AS (
  SELECT * EXCEPT(rn)
  FROM (
    SELECT *, ROW_NUMBER() OVER (PARTITION BY encounter_id ORDER BY ndc_code) AS rn
    FROM `healthcare-501522.heathcare_readmission.v_hpr_clean`
  )
  WHERE rn = 1
)
SELECT 'max_glu_serum' AS lab_test, max_glu_serum AS result, COUNT(*) AS encounter_count,
  ROUND(COUNT(*) / SUM(COUNT(*)) OVER (PARTITION BY 'max_glu_serum') * 100, 2) AS pct
FROM encounters
GROUP BY max_glu_serum

UNION ALL
SELECT 'A1Cresult', A1Cresult, COUNT(*),
  ROUND(COUNT(*) / SUM(COUNT(*)) OVER (PARTITION BY 'A1Cresult') * 100, 2)
FROM encounters
GROUP BY A1Cresult

ORDER BY lab_test, encounter_count DESC;

-- ============================================================


-- Query 17: Medication change distribution
WITH encounters AS (
  SELECT * EXCEPT(rn)
  FROM (
    SELECT *, ROW_NUMBER() OVER (PARTITION BY encounter_id ORDER BY ndc_code) AS rn
    FROM `healthcare-501522.heathcare_readmission.v_hpr_clean`
  )
  WHERE rn = 1
)
SELECT
  change,
  COUNT(*) AS encounter_count,
  ROUND(COUNT(*) / SUM(COUNT(*)) OVER () * 100, 2) AS pct
FROM encounters
GROUP BY change
ORDER BY encounter_count DESC;

-- ============================================================


-- Query 18: Top 15 medical specialties
WITH encounters AS (
  SELECT * EXCEPT(rn)
  FROM (
    SELECT *, ROW_NUMBER() OVER (PARTITION BY encounter_id ORDER BY ndc_code) AS rn
    FROM `healthcare-501522.heathcare_readmission.v_hpr_clean`
  )
  WHERE rn = 1
)
SELECT
  medical_specialty,
  COUNT(*) AS encounter_count,
  ROUND(COUNT(*) / SUM(COUNT(*)) OVER () * 100, 2) AS pct
FROM encounters
GROUP BY medical_specialty
ORDER BY encounter_count DESC
LIMIT 15;

-- ============================================================


-- Query 19: Top 10 payer codes
WITH encounters AS (
  SELECT * EXCEPT(rn)
  FROM (
    SELECT *, ROW_NUMBER() OVER (PARTITION BY encounter_id ORDER BY ndc_code) AS rn
    FROM `healthcare-501522.heathcare_readmission.v_hpr_clean`
  )
  WHERE rn = 1
)
SELECT
  payer_code,
  COUNT(*) AS encounter_count,
  ROUND(COUNT(*) / SUM(COUNT(*)) OVER () * 100, 2) AS pct
FROM encounters
GROUP BY payer_code
ORDER BY encounter_count DESC
LIMIT 10;


-- ############################################################
-- BLOCK 4: TARGET ANALYSIS

-- Query 20: Overall early readmission rate
WITH encounters AS (
  SELECT * EXCEPT(rn)
  FROM (
    SELECT *, ROW_NUMBER() OVER (PARTITION BY encounter_id ORDER BY ndc_code) AS rn
    FROM `healthcare-501522.heathcare_readmission.v_hpr_clean`
  )
  WHERE rn = 1
)
SELECT
  COUNT(*) AS total_encounters,
  COUNTIF(readmitted = '<30') AS early_readmit_count,
  ROUND(COUNTIF(readmitted = '<30') / COUNT(*) * 100, 2) AS early_readmit_pct,
  COUNTIF(readmitted IN ('<30', '>30')) AS any_readmit_count,
  ROUND(COUNTIF(readmitted IN ('<30', '>30')) / COUNT(*) * 100, 2) AS any_readmit_pct
FROM encounters;

-- ============================================================



-- Query 21: Readmission rates by race, gender, age
WITH encounters AS (
  SELECT * EXCEPT(rn)
  FROM (
    SELECT *, ROW_NUMBER() OVER (PARTITION BY encounter_id ORDER BY ndc_code) AS rn
    FROM `healthcare-501522.heathcare_readmission.v_hpr_clean`
  )
  WHERE rn = 1
)
SELECT 'race' AS dimension, race AS category,
  COUNT(*) AS encounters,
  COUNTIF(readmitted = '<30') AS early_readmit,
  ROUND(COUNTIF(readmitted = '<30') / COUNT(*) * 100, 2) AS early_readmit_pct,
  COUNTIF(readmitted IN ('<30', '>30')) AS any_readmit,
  ROUND(COUNTIF(readmitted IN ('<30', '>30')) / COUNT(*) * 100, 2) AS any_readmit_pct
FROM encounters
GROUP BY race

UNION ALL
SELECT 'gender', gender,
  COUNT(*),
  COUNTIF(readmitted = '<30'),
  ROUND(COUNTIF(readmitted = '<30') / COUNT(*) * 100, 2),
  COUNTIF(readmitted IN ('<30', '>30')),
  ROUND(COUNTIF(readmitted IN ('<30', '>30')) / COUNT(*) * 100, 2)
FROM encounters
GROUP BY gender

UNION ALL
SELECT 'age', age,
  COUNT(*),
  COUNTIF(readmitted = '<30'),
  ROUND(COUNTIF(readmitted = '<30') / COUNT(*) * 100, 2),
  COUNTIF(readmitted IN ('<30', '>30')),
  ROUND(COUNTIF(readmitted IN ('<30', '>30')) / COUNT(*) * 100, 2)
FROM encounters
GROUP BY age

ORDER BY dimension, early_readmit_pct DESC;


-- ============================================================


-- Query 22: Readmission by length of stay
WITH encounters AS (
  SELECT * EXCEPT(rn)
  FROM (
    SELECT *, ROW_NUMBER() OVER (PARTITION BY encounter_id ORDER BY ndc_code) AS rn
    FROM `healthcare-501522.heathcare_readmission.v_hpr_clean`
  )
  WHERE rn = 1
)
SELECT
  time_in_hospital AS days_in_hospital,
  COUNT(*) AS encounters,
  COUNTIF(readmitted = '<30') AS early_readmit,
  ROUND(COUNTIF(readmitted = '<30') / COUNT(*) * 100, 2) AS early_readmit_pct,
  COUNTIF(readmitted IN ('<30', '>30')) AS any_readmit,
  ROUND(COUNTIF(readmitted IN ('<30', '>30')) / COUNT(*) * 100, 2) AS any_readmit_pct
FROM encounters
GROUP BY time_in_hospital
ORDER BY time_in_hospital;


-- ============================================================


-- Query 23: Prior utilization vs readmission status
WITH encounters AS (
  SELECT * EXCEPT(rn)
  FROM (
    SELECT *, ROW_NUMBER() OVER (PARTITION BY encounter_id ORDER BY ndc_code) AS rn
    FROM `healthcare-501522.heathcare_readmission.v_hpr_clean`
  )
  WHERE rn = 1
)
SELECT
  readmitted,
  COUNT(*) AS encounters,
  ROUND(AVG(number_outpatient), 2) AS avg_prior_outpatient,
  ROUND(AVG(number_inpatient), 2) AS avg_prior_inpatient,
  ROUND(AVG(number_emergency), 2) AS avg_prior_emergency,
  ROUND(AVG(number_outpatient + number_inpatient + number_emergency), 2) AS avg_total_prior_visits
FROM encounters
GROUP BY readmitted
ORDER BY
  CASE readmitted
    WHEN '<30' THEN 1
    WHEN '>30' THEN 2
    ELSE 3
  END;


-- ============================================================
-- Query 24: Readmission by A1C and glucose results
WITH encounters AS (
  SELECT * EXCEPT(rn)
  FROM (
    SELECT *, ROW_NUMBER() OVER (PARTITION BY encounter_id ORDER BY ndc_code) AS rn
    FROM `healthcare-501522.heathcare_readmission.v_hpr_clean`
  )
  WHERE rn = 1
)
SELECT 'A1Cresult' AS lab_test, A1Cresult AS result,
  COUNT(*) AS encounters,
  COUNTIF(readmitted = '<30') AS early_readmit,
  ROUND(COUNTIF(readmitted = '<30') / COUNT(*) * 100, 2) AS early_readmit_pct
FROM encounters
GROUP BY A1Cresult

UNION ALL
SELECT 'max_glu_serum', max_glu_serum,
  COUNT(*),
  COUNTIF(readmitted = '<30'),
  ROUND(COUNTIF(readmitted = '<30') / COUNT(*) * 100, 2)
FROM encounters
GROUP BY max_glu_serum

ORDER BY lab_test, early_readmit_pct DESC;


-- ============================================================

-- Query 25: Readmission by medication change
WITH encounters AS (
  SELECT * EXCEPT(rn)
  FROM (
    SELECT *, ROW_NUMBER() OVER (PARTITION BY encounter_id ORDER BY ndc_code) AS rn
    FROM `healthcare-501522.heathcare_readmission.v_hpr_clean`
  )
  WHERE rn = 1
)
SELECT
  change,
  COUNT(*) AS encounters,
  COUNTIF(readmitted = '<30') AS early_readmit,
  ROUND(COUNTIF(readmitted = '<30') / COUNT(*) * 100, 2) AS early_readmit_pct,
  COUNTIF(readmitted IN ('<30', '>30')) AS any_readmit,
  ROUND(COUNTIF(readmitted IN ('<30', '>30')) / COUNT(*) * 100, 2) AS any_readmit_pct
FROM encounters
GROUP BY change
ORDER BY change;

-- ============================================================


-- Query 26: Readmission by admission type
WITH encounters AS (
  SELECT * EXCEPT(rn)
  FROM (
    SELECT *, ROW_NUMBER() OVER (PARTITION BY encounter_id ORDER BY ndc_code) AS rn
    FROM `healthcare-501522.heathcare_readmission.v_hpr_clean`
  )
  WHERE rn = 1
)
SELECT
  admission_type_id,
  COUNT(*) AS encounters,
  COUNTIF(readmitted = '<30') AS early_readmit,
  ROUND(COUNTIF(readmitted = '<30') / COUNT(*) * 100, 2) AS early_readmit_pct,
  COUNTIF(readmitted IN ('<30', '>30')) AS any_readmit,
  ROUND(COUNTIF(readmitted IN ('<30', '>30')) / COUNT(*) * 100, 2) AS any_readmit_pct
FROM encounters
GROUP BY admission_type_id
ORDER BY early_readmit_pct DESC;


-- ############################################################
-- BLOCK 5: ADVANCED INSIGHTS

-- Query 27: Single-row vs multi-row encounters
WITH encounter_stats AS (
  SELECT
    encounter_id,
    ANY_VALUE(readmitted) AS readmitted,
    ANY_VALUE(num_medications) AS num_medications,
    COUNT(*) AS row_count
  FROM `healthcare-501522.heathcare_readmission.v_hpr_clean`
  GROUP BY encounter_id
)
SELECT
  CASE WHEN row_count = 1 THEN 'single_row' ELSE 'multi_row' END AS encounter_type,
  COUNT(*) AS encounters,
  ROUND(AVG(num_medications), 2) AS avg_num_medications,
  ROUND(AVG(row_count), 2) AS avg_rows_per_encounter,
  COUNTIF(readmitted = '<30') AS early_readmit,
  ROUND(COUNTIF(readmitted = '<30') / COUNT(*) * 100, 2) AS early_readmit_pct,
  COUNTIF(readmitted IN ('<30', '>30')) AS any_readmit,
  ROUND(COUNTIF(readmitted IN ('<30', '>30')) / COUNT(*) * 100, 2) AS any_readmit_pct
FROM encounter_stats
GROUP BY encounter_type;


-- ============================================================
-- Query 28: Diabetes primary diagnosis vs other
WITH encounters AS (
  SELECT * EXCEPT(rn)
  FROM (
    SELECT *, ROW_NUMBER() OVER (PARTITION BY encounter_id ORDER BY ndc_code) AS rn
    FROM `healthcare-501522.heathcare_readmission.v_hpr_clean`
  )
  WHERE rn = 1
)
SELECT
  CASE
    WHEN STARTS_WITH(primary_diagnosis_code, '250') THEN 'Diabetes primary (250*)'
    ELSE 'Other primary diagnosis'
  END AS diagnosis_group,
  COUNT(*) AS encounters,
  COUNTIF(readmitted = '<30') AS early_readmit,
  ROUND(COUNTIF(readmitted = '<30') / COUNT(*) * 100, 2) AS early_readmit_pct,
  COUNTIF(readmitted IN ('<30', '>30')) AS any_readmit,
  ROUND(COUNTIF(readmitted IN ('<30', '>30')) / COUNT(*) * 100, 2) AS any_readmit_pct
FROM encounters
GROUP BY diagnosis_group;

-- ============================================================


-- Query 29: High-utilization patients (3+ encounters)
WITH patient_summary AS (
  SELECT
    patient_nbr,
    COUNT(DISTINCT encounter_id) AS total_encounters,
    COUNTIF(readmitted = '<30') AS early_readmit_encounters,
    COUNTIF(readmitted IN ('<30', '>30')) AS any_readmit_encounters
  FROM (
    SELECT * EXCEPT(rn)
    FROM (
      SELECT *, ROW_NUMBER() OVER (PARTITION BY encounter_id ORDER BY ndc_code) AS rn
      FROM `healthcare-501522.heathcare_readmission.v_hpr_clean`
    )
    WHERE rn = 1
  )
  GROUP BY patient_nbr
  HAVING COUNT(DISTINCT encounter_id) >= 3
)
SELECT
  COUNT(*) AS high_utilization_patients,
  ROUND(AVG(total_encounters), 2) AS avg_encounters_per_patient,
  MAX(total_encounters) AS max_encounters,
  SUM(early_readmit_encounters) AS total_early_readmits,
  SUM(any_readmit_encounters) AS total_any_readmits,
  ROUND(SUM(early_readmit_encounters) / SUM(total_encounters) * 100, 2) AS early_readmit_rate_pct,
  ROUND(SUM(any_readmit_encounters) / SUM(total_encounters) * 100, 2) AS any_readmit_rate_pct
FROM patient_summary;


-- ============================================================


-- Query 30: Executive KPI snapshot
WITH encounters AS (
  SELECT * EXCEPT(rn)
  FROM (
    SELECT *, ROW_NUMBER() OVER (PARTITION BY encounter_id ORDER BY ndc_code) AS rn
    FROM `healthcare-501522.heathcare_readmission.v_hpr_clean`
  )
  WHERE rn = 1
),
raw_rows AS (
  SELECT COUNT(*) AS total_medication_rows
  FROM `healthcare-501522.heathcare_readmission.v_hpr_clean`
)
SELECT
  r.total_medication_rows,
  COUNT(DISTINCT e.encounter_id) AS total_encounters,
  COUNT(DISTINCT e.patient_nbr) AS total_patients,
  ROUND(COUNTIF(e.readmitted = '<30') / COUNT(*) * 100, 2) AS early_readmit_pct,
  ROUND(COUNTIF(e.readmitted IN ('<30', '>30')) / COUNT(*) * 100, 2) AS any_readmit_pct,
  ROUND(AVG(e.time_in_hospital), 2) AS avg_length_of_stay,
  ROUND(AVG(e.num_medications), 2) AS avg_medications,
  ROUND(AVG(e.number_diagnoses), 2) AS avg_diagnoses,
  ROUND(COUNTIF(e.max_glu_serum != 'Not_Measured') / COUNT(*) * 100, 2) AS pct_glucose_measured,
  ROUND(COUNTIF(e.A1Cresult != 'Not_Measured') / COUNT(*) * 100, 2) AS pct_a1c_measured,
  ROUND(COUNTIF(e.change = 'Ch') / COUNT(*) * 100, 2) AS pct_medication_changed,
  ROUND(COUNTIF(e.medical_specialty = 'Unknown') / COUNT(*) * 100, 2) AS pct_unknown_specialty,
  ROUND(COUNTIF(e.payer_code = 'Unknown') / COUNT(*) * 100, 2) AS pct_unknown_payer
FROM encounters e
CROSS JOIN raw_rows r
GROUP BY r.total_medication_rows;
