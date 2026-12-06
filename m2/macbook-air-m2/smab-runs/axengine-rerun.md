# Small Model Agent Bench Report

- Model: `gemma-4-12b-it-assistant-mtp`
- Tool format: `native`
- Schema variant: `original`
- Cases: 28
- Overall score: **97.2%**
- Perfect-case rate: **96.4%**

## Dimension scores

| Dimension | Score |
|---|---:|
| arguments | 100.0% |
| planning | 100.0% |
| recovery | 100.0% |
| relevance | 83.3% |
| selection | 100.0% |
| state_tracking | 93.3% |
| stopping | 98.8% |

## Generalization and horizon

| Slice | Score |
|---|---:|
| split:core | 95.4% |
| split:ood | 100.0% |
| expected-calls:0 | 80.5% |
| expected-calls:1 | 100.0% |
| expected-calls:2 | 100.0% |
| expected-calls:3+ | 100.0% |

## Category scores

| Category | Score |
|---|---:|
| arguments | 100.0% |
| planning | 100.0% |
| recovery | 100.0% |
| relevance | 87.0% |
| selection | 100.0% |
| state_tracking | 100.0% |
| stopping | 100.0% |

## Lowest-scoring cases

| Case | Category | Score | Stop reason |
|---|---|---:|---|
| rel_005 | relevance | 22.2% | completed |
