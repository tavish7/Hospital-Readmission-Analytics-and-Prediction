# Hospital Readmission Analytics & Prediction

End-to-end analytics project that turns raw hospital encounter data into **actionable readmission insights** and a **deployable risk-scoring model**, with an executive **Power BI–style dashboard** for care operations and quality teams.

| | |
|---|---|
| **Dataset** | 101,766 encounters · 71,518 patients |
| **Target** | 30-day readmission (`readmitted = <30`) |
| **Class balance** | ~11.2% positive (imbalanced) |
| **Best model** | XGBoost @ threshold **0.45** |
| **Stack** | BigQuery · SQL · Python · scikit-learn · XGBoost · Power BI |

---

## Executive Summary

Unplanned hospital readmissions within 30 days are a major cost and quality metric for U.S. hospitals. CMS ties reimbursement to readmission performance, and each avoidable return drives avoidable cost, bed pressure, and patient harm.

This project answers three questions hospital leaders ask:

1. **How often** are we readmitting patients—and who is coming back?
2. **Which factors** (utilization, demographics, discharge path, medications) correlate with early return?
3. **Can we flag high-risk discharges** before the patient leaves, so care management can intervene?

The workflow moves from **cloud data engineering** (BigQuery cleaning views + 30+ analytical SQL queries) through **exploratory analysis and ML** (four classifiers, recall-focused threshold tuning) to **BI delivery** (KPI dashboards joined to model outputs at encounter grain).

---

## Business Problem

### Context

Hospital readmissions are among the most visible outcomes in value-based care. When a patient returns within 30 days, the organization absorbs extra clinical labor, capacity, and often penalty exposure—without necessarily improving long-term outcomes.

### Pain Points

- **Reactive care management** — High-risk patients are not prioritized consistently at discharge.
- **Siloed data** — Medication-level rows, missing-value codes (`?`), and multi-row encounters obscure encounter-level KPIs.
- **Misleading accuracy** — With ~89% non-readmissions, a naive “always predict no” model looks accurate but catches almost no real cases.
- **Limited executive visibility** — Leaders need trusted KPIs and drill paths by age, diagnosis, and utilization—not notebook-only outputs.

### Project Goal

Build a **repeatable analytics pipeline** that:

- Produces trustworthy **encounter-level** metrics for reporting.
- Surfaces **drivers of readmission** for quality and clinical operations.
- Delivers a **recall-oriented classifier** suitable for prioritizing outreach (not replacing clinician judgment).
- Connects predictions to a **dashboard** care teams can filter and explore.

---

## Approach

```mermaid
flowchart LR
  A[Raw HPR data] --> B[BigQuery v_hpr_clean]
  B --> C[SQL analytics layer]
  B --> D[Encounter CSV export]
  D --> E[Python EDA and modeling]
  E --> F[Model artifacts CSV]
  D --> G[Power BI semantic model]
  F --> G
  G --> H[Executive dashboard]
```

| Phase | Deliverable | Role |
|-------|-------------|------|
| **Data engineering** | `cleaning_view.sql`, `analytical_queries.sql` | Standardize missing values, dedupe to encounter grain, KPI SQL |
| **Analysis & ML** | `readmission_analysis.ipynb` | EDA, patient-level train/val/test split, 4 models, threshold tuning |
| **Model exports** | `models/*.csv`, `best_readmit_model.joblib` | Join predictions to BI; document metrics for stakeholders |
| **Visualization** | Power BI report (4 pages) | Self-serve slicing for operations and interview storytelling |

**Modeling choices that match the business:** patient-level splitting (no leakage across visits), class weights / `scale_pos_weight` for imbalance, and **recall-first** threshold selection (minimum precision guardrail) so more true readmissions are flagged for follow-up.

---

## Key Results

### Population KPIs (encounter grain)

| Metric | Value | Takeaway |
|--------|------:|----------|
| Unique patients | **71,518** | Large real-world scale |
| 30-day readmission rate | **11.16%** | Clear minority class—metrics must go beyond accuracy |
| Any readmission (&lt;30 or &gt;30 days) | **46.09%** | Many patients return eventually; 30-day window is the CMS-aligned target |
| Avg length of stay | **4.4 days** | LOS used as both KPI and model feature |
| Avg medications at discharge | **16.0** | Polypharmacy complexity is clinically relevant |

### Analytical Findings

- **Prior inpatient utilization** is the strongest signal in the tree model (`number_inpatient`, prior visit totals)—patients with heavy recent utilization are more likely to return within 30 days.
- **Discharge disposition** and **payer / specialty** categories rank highly—operational and access factors matter alongside clinical codes.
- **Diabetes-primary encounters** (ICD `250*`) show a **higher** early readmission rate (~**13.0%**) vs. other primaries (~**11.0%**)—a focused cohort for diabetes care management.
- **Linear correlations** with readmission are weak; **gradient boosting** captures non-linear patterns better than linear baselines alone.

### Predictive Model (held-out test set)

Four models were trained with imbalance handling; **XGBoost** was selected for **highest validation recall**, then threshold-tuned for operations.

| Model | Threshold | Recall | Precision | ROC-AUC | F1 |
|-------|----------:|-------:|----------:|--------:|---:|
| Logistic Regression | 0.50 | 51.0% | 16.8% | 0.633 | 0.253 |
| Random Forest | 0.50 | 52.1% | 17.7% | 0.649 | 0.264 |
| **XGBoost (selected)** | **0.45** | **66.4%** | **15.7%** | **0.656** | **0.255** |
| LightGBM | 0.50 | 51.4% | 18.3% | 0.652 | 0.269 |

**How to read this for stakeholders:** At threshold **0.45**, the model identifies about **two-thirds** of actual 30-day readmissions—appropriate when **missing a readmission is costlier than extra outreach**. Precision stays modest (~16%), so predictions should drive **prioritization**, not automatic clinical decisions.

**Top model features (XGBoost):** prior inpatient visits, discharge disposition, specialty, payer, age band, emergency visits, diagnoses count, time in hospital.

Full exports: `models/test_metrics.csv`, `models/feature_importance.csv`, `models/predictions.csv` (encounter-level scores for Power BI).

---

## Recommendations

### For hospital operations

1. **Targeted discharge planning** — Use risk scores and prior inpatient utilization to trigger social work / nurse follow-up within 48–72 hours for the highest deciles.
2. **Diabetes care pathway** — Run a dedicated readmission review for primary diabetes admissions (~13% early readmit vs. ~11% baseline).
3. **Disposition audit** — Partner with case management to review disposition categories over-represented in both analytics and model importance.
4. **Medication reconciliation** — Patients with more medications at discharge show higher risk in EDA; reinforce med review where `change` flags are present.

### For analytics & data teams

1. **Refresh pipeline** — Schedule BigQuery view refresh and append new encounters; re-score with the saved `best_readmit_model.joblib` bundle.
2. **Monitor drift** — Track monthly recall/precision and readmission base rate; recalibrate threshold if precision falls below agreed guardrails.
3. **Enrich features** — Add recency-weighted utilization, principal diagnosis groups, and post-discharge touchpoints when available.

### For product / BI consumers

1. **Use slicers consistently** — Age group, gender, and diagnosis group on every page so KPIs stay comparable.
2. **Treat “high probability” as a queue** — Combine `prediction_bucket` and clinical judgment; document escalation playbooks per unit.

---

## Dashboard

Interactive report structure (Power BI Desktop) with four pages aligned to stakeholder questions. Below are **portfolio snapshots** generated from the same datasets and metrics used in the report; replace with your `.pbix` screenshots anytime.

### 1. Hospital Overview — volume and headline KPIs

![Hospital Overview](docs/images/dashboard/01_hospital_overview.png)

### 2. Risk Analysis — who is readmitting

![Risk Analysis](docs/images/dashboard/02_risk_analysis.png)

### 3. Patient Behavior — utilization and medications

![Patient Behavior](docs/images/dashboard/03_patient_behavior.png)

### 4. Model Insights — scores, importance, model comparison

![Model Insights](docs/images/dashboard/04_model_insights.png)


---

## Getting Started

### Prerequisites

- Python 3.10+
- (Optional) Google BigQuery project for SQL assets
- (Optional) Power BI Desktop for the interactive report

### Python environment

```bash
cd "Project 4"
pip install -r requirements.txt
jupyter notebook readmission_analysis.ipynb
```

### Regenerate dashboard images for README

```bash
python scripts/generate_dashboard_previews.py
```

### Power BI

1. **Get Data → Text/CSV** → `Dataset/hpr_encounters_clean.csv`
2. **Get Data → Text/CSV** → `models/predictions.csv`, `models/feature_importance.csv`, `models/test_metrics.csv`
3. Create relationships on `encounter_id` (predictions → encounters).
4. Build measures such as `Readmission Rate % = DIVIDE(CALCULATE(COUNTROWS(Encounters), Encounters[readmitted]="<30"), COUNTROWS(Encounters))`.

---

## Skills Demonstrated

- **Healthcare analytics** — CMS-aligned 30-day readmission framing, imbalanced classification
- **Cloud SQL** — BigQuery views, window functions, data-quality auditing
- **Python data science** — pandas, visualization, scikit-learn, XGBoost / LightGBM
- **ML operations mindset** — patient-level splits, threshold tuning for recall, artifact export for BI
- **Data visualization** — executive KPI design, risk stratification, model transparency page
- **Communication** — translating model trade-offs into operational recommendations

---
