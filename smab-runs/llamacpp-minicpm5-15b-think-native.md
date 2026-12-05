# Small Model Agent Bench Report

- Model: `MiniCPM5-15B-A2.5B`
- Tool format: `native`
- Schema variant: `original`
- Cases: 28
- Overall score: **97.0%**
- Perfect-case rate: **85.7%**

## Dimension scores

| Dimension | Score |
|---|---:|
| arguments | 100.0% |
| planning | 100.0% |
| recovery | 100.0% |
| relevance | 100.0% |
| selection | 96.6% |
| state_tracking | 93.3% |
| stopping | 95.2% |

## Generalization and horizon

| Slice | Score |
|---|---:|
| split:core | 95.0% |
| split:ood | 100.0% |
| expected-calls:0 | 88.9% |
| expected-calls:1 | 98.5% |
| expected-calls:2 | 98.8% |
| expected-calls:3+ | 95.2% |

## Category scores

| Category | Score |
|---|---:|
| arguments | 100.0% |
| planning | 95.5% |
| recovery | 100.0% |
| relevance | 92.6% |
| selection | 94.5% |
| state_tracking | 100.0% |
| stopping | 100.0% |

## Lowest-scoring cases

| Case | Category | Score | Stop reason |
|---|---|---:|---|
| rel_005 | relevance | 55.6% | completed |
| sel_002 | selection | 77.8% | completed |
| plan_002 | planning | 90.5% | completed |
| plan_003 | planning | 91.7% | completed |
