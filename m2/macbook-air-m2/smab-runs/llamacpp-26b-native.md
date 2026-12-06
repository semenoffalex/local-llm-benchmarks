# Small Model Agent Bench Report

- Model: `gemma-4-26b-a4b`
- Tool format: `native`
- Schema variant: `original`
- Cases: 28
- Overall score: **97.6%**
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
| stopping | 97.9% |

## Generalization and horizon

| Slice | Score |
|---|---:|
| split:core | 97.4% |
| split:ood | 98.0% |
| expected-calls:0 | 85.8% |
| expected-calls:1 | 100.0% |
| expected-calls:2 | 98.6% |
| expected-calls:3+ | 100.0% |

## Category scores

| Category | Score |
|---|---:|
| arguments | 100.0% |
| planning | 100.0% |
| recovery | 97.5% |
| relevance | 90.5% |
| selection | 100.0% |
| state_tracking | 100.0% |
| stopping | 100.0% |

## Lowest-scoring cases

| Case | Category | Score | Stop reason |
|---|---|---:|---|
| rel_005 | relevance | 55.6% | completed |
| rel_003 | relevance | 87.5% | completed |
| recover_002 | recovery | 90.0% | completed |
