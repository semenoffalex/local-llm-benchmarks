# Small Model Agent Bench Report

- Model: `default`
- Tool format: `native`
- Schema variant: `original`
- Cases: 28
- Overall score: **96.6%**
- Perfect-case rate: **89.3%**

## Dimension scores

| Dimension | Score |
|---|---:|
| arguments | 94.2% |
| planning | 94.4% |
| recovery | 83.3% |
| relevance | 100.0% |
| selection | 100.0% |
| state_tracking | 86.7% |
| stopping | 100.0% |

## Generalization and horizon

| Slice | Score |
|---|---:|
| split:core | 96.9% |
| split:ood | 96.3% |
| expected-calls:0 | 100.0% |
| expected-calls:1 | 99.3% |
| expected-calls:2 | 88.1% |
| expected-calls:3+ | 100.0% |

## Category scores

| Category | Score |
|---|---:|
| arguments | 97.2% |
| planning | 100.0% |
| recovery | 79.2% |
| relevance | 100.0% |
| selection | 100.0% |
| state_tracking | 100.0% |
| stopping | 100.0% |

## Lowest-scoring cases

| Case | Category | Score | Stop reason |
|---|---|---:|---|
| recover_001 | recovery | 46.7% | completed |
| recover_002 | recovery | 70.0% | completed |
| arg_004 | arguments | 88.9% | completed |
