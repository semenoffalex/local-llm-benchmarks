# Small Model Agent Bench Report

- Model: `gemma-4-12b-it-4bit`
- Tool format: `native`
- Schema variant: `original`
- Cases: 28
- Overall score: **94.9%**
- Perfect-case rate: **89.3%**

## Dimension scores

| Dimension | Score |
|---|---:|
| arguments | 100.0% |
| planning | 100.0% |
| recovery | 100.0% |
| relevance | 66.7% |
| selection | 100.0% |
| state_tracking | 86.7% |
| stopping | 97.6% |

## Generalization and horizon

| Slice | Score |
|---|---:|
| split:core | 95.4% |
| split:ood | 94.1% |
| expected-calls:0 | 69.5% |
| expected-calls:1 | 100.0% |
| expected-calls:2 | 97.1% |
| expected-calls:3+ | 100.0% |

## Category scores

| Category | Score |
|---|---:|
| arguments | 100.0% |
| planning | 100.0% |
| recovery | 95.0% |
| relevance | 79.6% |
| selection | 100.0% |
| state_tracking | 100.0% |
| stopping | 100.0% |

## Lowest-scoring cases

| Case | Category | Score | Stop reason |
|---|---|---:|---|
| rel_005 | relevance | 22.2% | completed |
| rel_006 | relevance | 55.6% | completed |
| recover_002 | recovery | 80.0% | completed |
