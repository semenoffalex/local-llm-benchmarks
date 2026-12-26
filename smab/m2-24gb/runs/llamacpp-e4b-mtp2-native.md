# Small Model Agent Bench Report

- Model: `gemma-4-e4b`
- Tool format: `native`
- Schema variant: `original`
- Cases: 28
- Overall score: **98.9%**
- Perfect-case rate: **92.9%**

## Dimension scores

| Dimension | Score |
|---|---:|
| arguments | 97.8% |
| planning | 100.0% |
| recovery | 100.0% |
| relevance | 100.0% |
| selection | 100.0% |
| state_tracking | 93.3% |
| stopping | 100.0% |

## Generalization and horizon

| Slice | Score |
|---|---:|
| split:core | 98.8% |
| split:ood | 99.1% |
| expected-calls:0 | 100.0% |
| expected-calls:1 | 100.0% |
| expected-calls:2 | 98.6% |
| expected-calls:3+ | 90.0% |

## Category scores

| Category | Score |
|---|---:|
| arguments | 100.0% |
| planning | 95.0% |
| recovery | 97.5% |
| relevance | 100.0% |
| selection | 100.0% |
| state_tracking | 100.0% |
| stopping | 100.0% |

## Lowest-scoring cases

| Case | Category | Score | Stop reason |
|---|---|---:|---|
| plan_002 | planning | 80.0% | completed |
| recover_002 | recovery | 90.0% | completed |
