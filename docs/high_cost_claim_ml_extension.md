# High-Cost Claim Risk Flag ML Extension

## Purpose

This document records the optional machine learning section of the workers
compensation reporting portfolio. The extension is designed as an exploratory
high-cost claim risk flag, using a curated SQL modelling view and a small
modular Python pipeline.

The flag is included to demonstrate practical machine learning workflow design,
feature governance, leakage control, model comparison, and portfolio evidence
generation. It is not part of the formal Excel financial pack, Power BI
management report, or FOI-style controlled extract.

## Status

The ML extension is in progress. The SQL modelling view, shared configuration,
data loader, feature engineering module, and model registry have been designed
and smoke-tested. Training, evaluation, model comparison, output export, and
final documentation are still to be completed.

## Source Dataset

The Python pipeline reads from:

```text
dbo.vw_high_cost_claim_model_dataset
```

The view is created by:

```text
sql/09_ml/01_high_cost_claim_model_dataset.sql
```

The view is claim-level, reporting-safe, and based on curated SQL outputs rather
than raw source extracts. It excludes direct worker identifiers, raw claim
numbers, payment identifiers, incident identifiers, raw record identifiers, and
source-system identifiers.

Current validation results:

| Check | Result |
| --- | ---: |
| Model rows | 2,000 |
| High-cost target rows | 200 |
| High-cost target rate | 10.00% |
| Model-record review/caveat rows | 194 |

## Target Definition

The supervised target column is:

```text
target_high_cost_claim_flag
```

This flag is derived from the curated P90 claim-cost flag in
`mart.claims_financial`. The threshold is historical and synthetic for this
portfolio project.

Payment, recovery, GST, net payment, claim cost, and high-cost threshold amount
fields are deliberately excluded from model inputs to avoid target leakage.

## Feature Set Decision

The project deliberately uses one production-conservative feature set. This is
intentional because several richer lifecycle fields may not be available at the
intended production scoring point, or may only be known after claim development
has already occurred.

The selected model input features are:

| Feature | Type | Rationale |
| --- | --- | --- |
| `agency_reporting_name` | Categorical | Usually known at claim lodgement; useful for portfolio segmentation. |
| `business_unit_reporting_name` | Categorical | Usually known at claim lodgement; may reflect operational context. |
| `workplace_region` | Categorical | Safer than exact workplace and generally known early. |
| `workplace_type` | Categorical | Reference-data feature that should be available early. |
| `claim_type_group` | Categorical | Used as the initial grouped claim type assumption. |
| `injury_type_group` | Categorical | Derived from initial injury classification. |
| `psychological_physical_group` | Categorical | Important cost-pattern feature, but should be monitored for bias. |
| `report_lag_band` | Categorical | Uses incident and report timing, generally available early. |
| `serious_incident_flag` | Binary | Incident severity signal known at or near lodgement. |
| `lost_time_flag` | Binary | Used as an early-warning portfolio assumption only. |

`lost_time_flag` should only be used in a real production model if it is known
at lodgement or within a clearly defined early scoring window. It should not be
used as final mature claim status.

## Excluded Fields

The first project version excludes these fields from model inputs:

| Field group | Reason |
| --- | --- |
| Payment and cost amounts | Direct target leakage risk. |
| `days_lost_to_date` and `days_lost_band` | May represent mature claim development rather than early information. |
| Claim status fields | May reflect later claim handling or final status. |
| Liability status fields | Accepted/rejected decisions may be known after assessment. |
| Claim age fields | Must be tied to a fixed scoring date to avoid timing leakage. |
| Return-to-work outcome fields | Often outcome or management-process signals. |
| Injury-management case counts | May reflect intervention decisions after triage. |
| Review and caveat flags | Retained for profiling and governance, not first-pass training. |

## Python Package Design

The ML extension is structured as:

```text
scripts/ml_high_cost_claims/
```

Current modules:

| Module | Purpose |
| --- | --- |
| `config.py` | Shared settings, SQL source, feature list, target, output paths, training parameters, and model grids. |
| `data_loader.py` | Loads the full SQL modelling view and runs basic structural validation. |
| `feature_engineering.py` | Validates required columns, splits `X`, `y`, and profile data, and builds the preprocessing transformer. |
| `model_registry.py` | Registers logistic regression, decision tree, random forest, and optional XGBoost candidate models. |
| `train.py` | Planned training and hyperparameter-selection workflow. |
| `evaluate.py` | Planned reusable model evaluation metrics. |
| `compare_models.py` | Planned model comparison and baseline comparison workflow. |
| `export_outputs.py` | Planned evidence export functions. |
| `run_pipeline.py` | Planned end-to-end runner. |

## Preprocessing Design

Categorical features are imputed with `Unknown` and one-hot encoded. Unknown
categories at scoring time are ignored by the encoder rather than causing the
pipeline to fail.

Binary features are imputed with the most frequent value and passed through as
numeric flags.

Preprocessing is intended to run inside the scikit-learn pipeline during
training and cross-validation, rather than being fitted on the full dataset in
advance.

## Candidate Models

The planned model comparison includes:

- logistic regression;
- decision tree;
- random forest;
- XGBoost, if installed.

The training workflow will use repeatable random seeds, stratified train/test
splitting, cross-validation, and parameter search.

The selected metric for parameter search is:

```text
average_precision
```

This is appropriate because the positive high-cost class is only 10% of the
dataset.

## Planned Evaluation Outputs

The evaluation design includes:

- ROC AUC;
- average precision;
- top-rank capture rate as the primary operational review-prioritisation
  metric;
- precision, recall, F1, accuracy, and confusion matrix as validation outputs
  retained in code but not emphasised in the portfolio narrative.

The model comparison should also compare candidate models against no-flag and
random-selection baselines. A metric-leading model should only be selected if it
adds value beyond those baselines.

Metric definitions, formulas, and interpretation notes are documented in:

```text
docs/high_cost_claim_ml_metrics.md
```

## Model Comparison Results

The model comparison output is stored in:

```text
data/analysis_outputs/high_cost_claim_model/model_comparison.csv
```

XGBoost was the metric-leading model in the exported comparison results.

| Model | Candidate rank | ROC AUC | Average precision | Top-rank capture rate |
| --- | ---: | ---: | ---: | ---: |
| XGBoost | 1 | 0.8544 | 0.4783 | 0.45 |
| Random forest | 2 | 0.8394 | 0.4430 | 0.40 |
| Logistic regression | 3 | 0.8440 | 0.3997 | 0.375 |
| Decision tree | 4 | 0.8051 | 0.3988 | 0.40 |
| Random-selection baseline | n/a | 0.4635 | 0.1068 | 0.10 |
| No-flag baseline | n/a | 0.5000 | 0.1000 | 0.00 |

### Top-Rank Capture Rate

The XGBoost model achieved:

$$
\text{Top-rank capture rate} = 0.45
$$

In plain terms, when claims are ranked by the XGBoost risk score, the model
captures 18 of the 40 actual high-cost claims in the top 10% review group.

This supports the intended use case: ranked triage for early claim review. It
does not mean the model makes a final high-cost determination for an isolated
claim.

### ROC AUC

The XGBoost model achieved:

$$
\text{ROC AUC} = 0.8544
$$

If we randomly pick one actual high-cost claim and one non-high-cost claim,
there is about an 85.44% chance the model gives the high-cost claim a higher
risk score.

So 0.8544 indicates strong ranking separation. Random guessing would be about
0.50.

### Average Precision

The XGBoost model achieved:

$$
\text{Average precision} = 0.4783
$$

Average precision focuses on the positive class: high-cost claims. Across the
ranked risk list, the model's precision for identifying actual high-cost claims
averages about 47.8% as recall increases.

The result indicates that high-cost claims are substantially concentrated
toward the top of the predicted-risk ranking. This supports using the model as a
triage tool to prioritise claims for early review, especially when high-cost
claims are relatively rare.

Average precision should be interpreted relative to the underlying high-cost
claim rate. It does not mean the model is 47.8% accurate. The no-signal
baseline is about 0.10 because high-cost claims make up about 10% of the
dataset. The XGBoost ranked list is therefore much richer in true high-cost
claims than random selection, providing roughly 4.8 times lift over the 10%
base rate in precision-recall ranking performance.

### Metric-Leading Model And Baseline Lift

XGBoost is the metric-leading model because it has the strongest average
precision and top-ranked review performance in the comparison output. Its
cross-validation average precision was 0.4908 and its holdout average precision
was 0.4783, indicating that the model generalised reasonably from training to
holdout evaluation in this synthetic portfolio exercise.

Compared with the random-selection baseline, XGBoost provides material lift:

| Measure | XGBoost | Random selection | Lift |
| --- | ---: | ---: | ---: |
| Average precision | 0.4783 | 0.1068 | 4.48x |
| Top-rank capture rate | 0.45 | 0.10 | 4.50x |
| True high-cost claims captured in top 10% | 18 | 4 | 4.50x |

This means that, at the same review volume of 40 claims from the 400-record
holdout batch, XGBoost captured 18 high-cost claims while random selection
captured 4.

The no-flag baseline has 0.90 accuracy because the positive high-cost class is
only 10% of the data. However, it captures no high-cost claims:

| Measure | No-flag baseline |
| --- | ---: |
| Accuracy | 0.90 |
| True positives | 0 |
| Recall | 0.00 |
| Top-rank capture rate | 0.00 |

For this use case, the no-flag baseline demonstrates why accuracy is not a
suitable success metric. The business value is not in correctly identifying the
many ordinary non-high-cost claims; it is in concentrating scarce review effort
on claims that are more likely to become high cost.

## Scored Claims Review Output

The ranked scored-claims output is stored in:

```text
data/analysis_outputs/high_cost_claim_model/scored_claims.csv
```

This file is an operational-style review-prioritisation output. It is not the
primary model accuracy evidence; model lift and validation performance are
evidenced in `model_comparison.csv`.

The scored output contains 400 holdout records and applies the top-ranked 10%
review-selection design:

| Review flag | Record count |
| ---: | ---: |
| 1 | 40 |
| 0 | 360 |

The review flag is assigned after ranking the scored batch by XGBoost risk
score. The top 40 records are flagged for review, matching the 10% selection
rate.

Score separation in the output is consistent with a ranked triage list:

| Group | Record count | Minimum score | Maximum score | Average score |
| --- | ---: | ---: | ---: | ---: |
| All scored records | 400 | 0.0031 | 0.7374 | 0.0980 |
| Flagged top 10% | 40 | 0.3216 | 0.7374 | 0.4265 |
| Not flagged | 360 | 0.0031 | 0.3194 | 0.0615 |

The output includes reporting-safe profile and scoring fields:

| Field | Interpretation |
| --- | --- |
| `model_row_number` | Reporting-safe model row identifier. |
| `reporting_period` | Period scored. |
| `model_record_review_required_flag` | Governance/profile caveat flag, not a model feature. |
| `predicted_high_cost_risk_score` | XGBoost risk score for high-cost claim risk. |
| `predicted_high_cost_score_rank` | Rank within the scored batch, where 1 is highest risk. |
| `predicted_high_cost_score_percentile` | Relative score percentile. |
| `predicted_high_cost_review_flag` | Top-ranked review flag. |

The scored output supports the intended workflow: score all eligible claims in a
defined batch, rank them, and prioritise the highest-scoring records for early
claim review. It deliberately avoids direct worker identifiers and does not
represent an automated entitlement, liability, or claim acceptance decision.

## Interpretable Feature Outputs

The interpretable companion output is stored in:

```text
data/analysis_outputs/high_cost_claim_model/interpretable_feature_importance.csv
```

This file contains interpretation outputs from two simpler companion models:

| Model | Output type | Rows |
| --- | --- | ---: |
| Logistic regression | Coefficients | 49 |
| Decision tree | Feature importance | 49 |

These outputs are not used to override the metric-leading model selection.
XGBoost remains the metric-leading model by validation performance. Logistic
regression and decision tree outputs are included to support transparent
discussion of feature associations.

### Logistic Regression Interpretation

Logistic regression coefficients show the direction and strength of association
with the high-cost target after one-hot encoding.

Positive coefficients indicate features associated with higher modelled
high-cost risk. Negative coefficients indicate features associated with lower
modelled high-cost risk, conditional on the other encoded features in the
model.

Top absolute logistic-regression coefficients:

| Feature | Coefficient | Interpretation |
| --- | ---: | --- |
| `claim_type_group_Common Law` | 4.7090 | Strong positive association with the high-cost target. |
| `lost_time_flag` | 4.5698 | Strong positive association with high-cost risk. |
| `claim_type_group_Other Claim Type` | -2.3570 | Lower association relative to the encoded model structure. |
| `claim_type_group_Lost Time` | -1.8506 | Lower association after lost-time flag and other fields are already included. |
| `claim_type_group_Medical Only` | -1.7157 | Lower association in the fitted model. |
| `injury_type_group_Review or Other` | -1.0603 | Lower association in the fitted model. |
| `psychological_physical_group_Review or Other` | -1.0603 | Lower association in the fitted model. |

The logistic model strongly points to `claim_type_group_Common Law` and
`lost_time_flag` as the clearest positive signals. Psychological injury and
serious incident status are also positive, but lower in the ranked coefficient
list:

| Feature | Coefficient |
| --- | ---: |
| `psychological_physical_group_Psychological Injury` | 0.4712 |
| `injury_type_group_Psychological Injury` | 0.4712 |
| `serious_incident_flag` | 0.3642 |

The relationship between `lost_time_flag` and `claim_type_group_Lost Time`
requires careful interpretation. `claim_type_group_Lost Time` is a claim type
classification, while `lost_time_flag` is a binary lost-time characteristic.
They are related but not identical. A claim can have lost-time characteristics
without being classified as a Lost Time claim type, and Common Law claims can
also carry high-cost risk.

The positive `lost_time_flag` coefficient means the model sees lost-time
characteristics as a strong high-cost signal. The negative
`claim_type_group_Lost Time` coefficient does not mean lost-time claims are low
risk overall. It means that, after accounting for `lost_time_flag` and the other
encoded categories, the Lost Time claim-type category contributes less high-cost
signal than stronger categories such as Common Law in this fitted model.

### Decision Tree Interpretation

Decision-tree feature importance shows which features were most useful for
splitting records into higher-risk and lower-risk groups. Unlike logistic
coefficients, tree importance does not show positive or negative direction by
itself.

Top decision-tree importance values:

| Feature | Importance | Interpretation |
| --- | ---: | --- |
| `psychological_physical_group_Psychological Injury` | 0.3299 | Most useful split feature in the tree. |
| `claim_type_group_Common Law` | 0.2135 | Major split feature. |
| `lost_time_flag` | 0.1463 | Major split feature. |
| `business_unit_reporting_name_Health Directorate Business Unit 2` | 0.0605 | Local segmentation signal. |
| `workplace_type_Service Centre` | 0.0524 | Workplace-context split. |
| `serious_incident_flag` | 0.0438 | Severity-related split. |

The decision tree emphasises psychological injury, Common Law claim type, and
lost-time characteristics as the strongest interpretable segmentation signals.

### Combined Interpretation

The interpretable companion models broadly agree on the important signal
families:

| Signal family | Interpretation |
| --- | --- |
| Claim type | Common Law appears as a strong high-cost risk signal. |
| Lost-time characteristics | `lost_time_flag` is important in both models. |
| Psychological injury grouping | Psychological injury is important in the tree and positive in logistic regression. |
| Serious incident flag | Smaller but relevant severity-related signal. |
| Organisational/workplace context | Business unit, agency, workplace type, and region provide segmentation signal. |

These outputs support explanation of model behaviour, but they should be treated
as synthetic-data model associations, not causal drivers of claim cost. They are
useful for interview discussion because they show that the model is not a black
box: the ranking signal is broadly aligned with plausible claim-risk dimensions
such as claim type, lost-time characteristics, injury grouping, and severity.

## Planned Evidence Files

Evidence outputs will be written under:

```text
data/analysis_outputs/high_cost_claim_model/
```

Planned files:

| File | Purpose |
| --- | --- |
| `model_comparison.csv` | Compare metrics across candidate models and baseline. |
| `metric_leader_metrics.csv` | Store the metric-leading model's metrics. |
| `interpretable_feature_importance.csv` | Store logistic-regression coefficients and decision-tree feature importance for interpretation. |
| `scored_claims.csv` | Store scored model outputs for portfolio inspection. |
| `train_test_profile.csv` | Confirm train/test split balance and review-record distribution. |
| `output_manifest.csv` | Record the exported evidence files. |

## Governance Caveats

This extension is exploratory only.

The flag is not used for:

- entitlement decisions;
- claim acceptance or rejection;
- worker performance management;
- formal financial reporting;
- certified actuarial valuation;
- FOI release decisions.

The model uses synthetic data and should be interpreted as a portfolio
demonstration of workflow design, not as a production-ready risk model.

Before any real production use, the model would require formal governance,
privacy assessment, bias testing, feature availability controls, model
monitoring, documentation of scoring timing, approval by business owners, and
clear human-review processes.
