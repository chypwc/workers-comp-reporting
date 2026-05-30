# High-Cost Claim ML Metrics

## Purpose

This note documents the metrics used for the optional high-cost claim machine
learning extension. The model is framed as a risk-scoring and batch
prioritisation tool:

```text
The model generates a risk score for each eligible claim. Review flags are
assigned by ranking scored claims within a defined operational batch, subject to
available review capacity. The score supports triage and prioritisation; it
does not replace claim manager judgement.
```

Single-claim classification would require a separately calibrated absolute
score threshold and is outside this portfolio demonstration.

## Target And Scoring Context

The target is:

```text
target_high_cost_claim_flag
```

It identifies the historical top-decile high-cost claims in the synthetic
portfolio. Because the positive class rate is about 10%, the model is evaluated
primarily as a ranking model rather than as a default 0.5-threshold classifier.

The model output is called:

```text
risk_score
```

For probability-based classifiers, this score is the predicted probability of
the positive class. In this portfolio, it is interpreted as a relative ranking
signal, not as a final individual decision.

## Average Precision

Average precision summarises precision across the ranked list of model scores.
Records are sorted from highest risk score to lowest risk score.

Let:

$$
\begin{aligned}
P &= \text{total positive records} \\
k &= \text{rank position in the sorted list} \\
y_k &= 1 \text{ if the record at rank } k \text{ is positive, otherwise } 0 \\
TP_k &= \text{number of positives in the top } k \text{ records} \\
\text{Precision@}k &= \frac{TP_k}{k} \\
\text{Recall@}k &= \frac{TP_k}{P}
\end{aligned}
$$

The threshold-step definition is:

$$
AP = \sum_n (\text{Recall}_n - \text{Recall}_{n-1}) \times \text{Precision}_n
$$

When the score threshold moves down the ranked list, recall only increases when
a positive record is added. For a positive record at rank `k`:

$$
\begin{aligned}
\text{Recall@}k - \text{Recall@}(k-1)
&= \frac{TP_k}{P} - \frac{TP_{k-1}}{P} \\
&= \frac{TP_k - TP_{k-1}}{P} \\
&= \frac{1}{P}
\end{aligned}
$$

Negative records do not increase recall, so they contribute zero directly to
average precision.

Therefore:

$$
AP = \frac{1}{P} \sum_{k:y_k=1} \text{Precision@}k
$$

Interpretation:

```text
Average precision is the average precision measured at the ranks where true
high-cost claims appear.
```

For this project, a no-signal model should have average precision near the
positive class rate:

$$
\text{Positive rate} = \frac{200}{2000} = 0.10
$$

The trained model average precision around 0.48 to 0.52 indicates meaningful
ranking lift over the no-signal baseline.

## No-Flag Baseline Average Precision

The no-flag baseline gives every record the same score. There is no useful
ranking.

In a 400-row holdout test set with about 40 positives:

$$
\begin{aligned}
N &= 400 \\
P &= 40 \\
\text{Base positive rate} &= \frac{P}{N} = \frac{40}{400} = 0.10
\end{aligned}
$$

Because all scores are tied, the precision-recall curve has one effective
threshold where all records are selected:

$$
\begin{aligned}
\text{Recall increase} &= 1 - 0 = 1 \\
\text{Precision} &= \frac{P}{N} = 0.10
\end{aligned}
$$

Using the threshold-step formula:

$$
\begin{aligned}
AP &= (\text{Recall}_1 - \text{Recall}_0) \times \text{Precision}_1 \\
&= (1 - 0) \times 0.10 \\
&= 0.10
\end{aligned}
$$

This does not mean the no-flag baseline finds high-cost claims. It means the
baseline provides no ranking signal beyond the overall positive class rate.

## Random-Selection Baseline Average Precision

The random-selection baseline assigns random risk scores. It creates a ranking,
but the ranking is unrelated to the target.

For any top `k` records in a random ranking, the expected number of positives is:

$$
E[\text{positives in top } k] = k \times \frac{P}{N}
$$

Precision at rank `k` is:

$$
\text{Precision@}k = \frac{\text{positives in top } k}{k}
$$

Because `k` is fixed:

$$
\begin{aligned}
E[\text{Precision@}k]
&= E\left[\frac{\text{positives in top } k}{k}\right] \\
&= \frac{E[\text{positives in top } k]}{k} \\
&= \frac{k \times \frac{P}{N}}{k} \\
&= \frac{P}{N}
\end{aligned}
$$

So for a random ranking:

$$
E[AP] \approx \frac{P}{N}
$$

In this project, the expected random average precision is approximately:

$$
\frac{40}{400} = 0.10
$$

Observed values can vary slightly by train/test split and random seed. A value
near 0.10 is expected; a trained model materially above 0.10 shows ranking lift.

## ROC AUC

ROC AUC measures whether positive records tend to receive higher risk scores
than negative records.

A useful interpretation is:

$$
\text{ROC AUC}
= P(\text{risk score of random positive} > \text{risk score of random negative})
$$

Typical interpretation:

| ROC AUC | Meaning |
| ---: | --- |
| 0.50 | No better than random ranking |
| 0.70 to 0.80 | Useful separation |
| 0.80+ | Strong separation |

The project uses ROC AUC as a secondary ranking metric. Average precision is
more important because the high-cost class is imbalanced.

## Top-Rank Capture Rate

Top-rank capture rate is the primary operational review metric.

For a selection rate `s`, such as 10%:

```text
1. Score all records in the operational batch.
2. Sort records by risk_score from highest to lowest.
3. Select the top s share of records.
4. Calculate how many true high-cost claims are captured.
```

Formula:

$$
\text{Top-rank capture rate}
= \frac{\text{true positives in selected top-ranked group}}
{\text{total actual positives}}
$$

Example:

```text
Test records = 400
Actual high-cost claims = 40
Top 10% selected = 40 records
True high-cost claims captured in selected group = 18
```

Then:

$$
\text{Top-rank capture rate} = \frac{18}{40} = 0.45
$$

Random top-10% selection would be expected to capture about:

$$
\text{Expected random top-10 percent capture} = \frac{4}{40} = 0.10
$$

So a top-rank capture rate of 0.45 means the model captured about 4.5 times as
many high-cost claims as random selection at the same review volume.

## Precision, Recall, And F1

Precision, recall, and F1 are retained in the Python output for validation, but
they are not the main portfolio metrics.

For the rank-based review flag:

$$
\begin{aligned}
\text{Precision} &= \frac{\text{true positives}}{\text{predicted positives}} \\
\text{Recall} &= \frac{\text{true positives}}{\text{actual positives}} \\
F1 &= \frac{2 \times \text{Precision} \times \text{Recall}}
{\text{Precision} + \text{Recall}}
\end{aligned}
$$

When the target positive rate is 10% and the selected review group is also 10%,
the number of predicted positives often equals the number of actual positives.
In that situation, precision and recall can be numerically equal:

$$
\begin{aligned}
\text{Predicted positives} &= 40 \\
\text{Actual positives} &= 40 \\
\text{True positives} &= 18 \\
\text{Precision} &= \frac{18}{40} = 0.45 \\
\text{Recall} &= \frac{18}{40} = 0.45 \\
F1 &= 0.45
\end{aligned}
$$

This is mathematically correct, but it is harder to explain quickly than
top-rank capture rate. For portfolio documentation, top-rank capture rate is the
cleaner operational metric.

## Accuracy

Accuracy is retained for completeness but is not used as a model-selection
metric.

Formula:

$$
\text{Accuracy} = \frac{\text{correct predictions}}{\text{total records}}
$$

With a 10% positive class rate, a no-flag baseline can achieve about 90%
accuracy by predicting every claim as non-high-cost:

$$
\frac{360 \text{ correct negatives}}{400 \text{ records}} = 0.90
$$

This is misleading because it captures no high-cost claims. For that reason,
accuracy is treated as a cautionary metric rather than a success measure.

## Metric Selection Summary

The portfolio should emphasise:

| Metric | Role |
| --- | --- |
| Average precision | Primary model-selection metric for imbalanced ranking. |
| ROC AUC | Secondary ranking-separation metric. |
| Top-rank capture rate | Primary operational review-prioritisation metric. |
| Precision, recall, F1 | Retained in code for validation, not emphasised in narrative. |
| Accuracy | Retained as a cautionary metric only. |

## Interpretation Caveat

The model should be described as a claim-review prioritisation aid. It does not
make a final high-cost determination for an isolated claim. A single-claim
classification workflow would require a separately calibrated score threshold,
business approval, monitoring, and governance documentation.
