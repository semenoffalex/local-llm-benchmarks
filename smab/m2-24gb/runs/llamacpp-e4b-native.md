# Small Model Agent Bench Report

- Model: `e4b`
- Tool format: `native`
- Schema variant: `original`
- Cases: 28
- Overall score: **98.5%**
- Perfect-case rate: **89.3%**

## Dimension scores

| Dimension | Score |
|---|---:|
| arguments | 97.8% |
| planning | 100.0% |
| recovery | 100.0% |
| relevance | 100.0% |
| selection | 100.0% |
| state_tracking | 93.3% |
| stopping | 98.8% |

## Generalization and horizon

| Slice | Score |
|---|---:|
| split:core | 98.8% |
| split:ood | 98.1% |
| expected-calls:0 | 100.0% |
| expected-calls:1 | 100.0% |
| expected-calls:2 | 97.0% |
| expected-calls:3+ | 90.0% |

## Category scores

| Category | Score |
|---|---:|
| arguments | 100.0% |
| planning | 95.0% |
| recovery | 97.5% |
| relevance | 100.0% |
| selection | 100.0% |
| state_tracking | 94.5% |
| stopping | 100.0% |

## Lowest-scoring cases

| Case | Category | Score | Stop reason |
|---|---|---:|---|
| plan_002 | planning | 80.0% | completed |
| state_002 | state_tracking | 88.9% | completed |
| recover_002 | recovery | 90.0% | completed |
