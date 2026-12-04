-- Source table: healthcare-501522.heathcare_readmission.hpr
-- Creates view: healthcare-501522.heathcare_readmission.v_hpr_clean


CREATE OR REPLACE VIEW `healthcare-501522.heathcare_readmission.v_hpr_clean` AS
SELECT
  encounter_id,
  patient_nbr,

  -- Demographics
  CASE WHEN race = '?' THEN 'Unknown' ELSE race END AS race,
  CASE WHEN gender IN ('?', 'Unknown/Invalid') THEN 'Unknown' ELSE gender END AS gender,
  age,
  CASE WHEN weight = '?' THEN 'Unknown' ELSE weight END AS weight,

  -- Admission
  admission_type_id,
  discharge_disposition_id,
  admission_source_id,
  time_in_hospital,
  CASE WHEN payer_code = '?' THEN 'Unknown' ELSE payer_code END AS payer_code,
  CASE WHEN medical_specialty = '?' THEN 'Unknown' ELSE medical_specialty END AS medical_specialty,

  -- Diagnosis codes
  CASE WHEN primary_diagnosis_code = '?' THEN 'Unknown' ELSE primary_diagnosis_code END AS primary_diagnosis_code,
  CASE
    WHEN other_diagnosis_codes = '?' THEN 'Unknown'
    WHEN other_diagnosis_codes LIKE '%?%' THEN REPLACE(other_diagnosis_codes, '?', 'Unknown')
    ELSE other_diagnosis_codes
  END AS other_diagnosis_codes,

 
  number_outpatient,
  number_inpatient,
  number_emergency,
  num_lab_procedures,
  number_diagnoses,
  num_medications,
  num_procedures,

  -- Medication row
  NULLIF(TRIM(ndc_code), '') AS ndc_code,

  -- Lab results
  CASE WHEN max_glu_serum = 'None' THEN 'Not_Measured' ELSE max_glu_serum END AS max_glu_serum,
  CASE WHEN A1Cresult = 'None' THEN 'Not_Measured' ELSE A1Cresult END AS A1Cresult,

  change,
  readmitted

FROM `healthcare-501522.heathcare_readmission.hpr`;
