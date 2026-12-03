# Small Model Agent Bench Report

- Model: `north-mini-code`
- Tool format: `native`
- Schema variant: `original`
- Cases: 28
- Overall score: **92.0%**
- Perfect-case rate: **82.1%**

## Dimension scores

| Dimension | Score |
|---|---:|
| arguments | 94.2% |
| planning | 100.0% |
| recovery | 100.0% |
| relevance | 66.7% |
| selection | 92.9% |
| state_tracking | 86.7% |
| stopping | 97.6% |

## Generalization and horizon

| Slice | Score |
|---|---:|
| split:core | 89.4% |
| split:ood | 96.0% |
| expected-calls:0 | 69.5% |
| expected-calls:1 | 94.8% |
| expected-calls:2 | 96.4% |
| expected-calls:3+ | 100.0% |

## Category scores

| Category | Score |
|---|---:|
| arguments | 97.2% |
| planning | 93.8% |
| recovery | 100.0% |
| relevance | 79.6% |
| selection | 83.3% |
| state_tracking | 100.0% |
| stopping | 100.0% |

## Lowest-scoring cases

| Case | Category | Score | Stop reason |
|---|---|---:|---|
| rel_005 | relevance | 22.2% | completed |
| sel_001 | selection | 33.3% | completed |
| rel_006 | relevance | 55.6% | completed |
| plan_003 | planning | 75.0% | completed |
| arg_003 | arguments | 88.9% | completed |
