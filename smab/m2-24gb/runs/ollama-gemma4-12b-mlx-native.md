# Small Model Agent Bench Report

- Model: `gemma4:12b-mlx`
- Tool format: `native`
- Schema variant: `original`
- Cases: 28
- Overall score: **94.8%**
- Perfect-case rate: **89.3%**

## Dimension scores

| Dimension | Score |
|---|---:|
| arguments | 100.0% |
| planning | 100.0% |
| recovery | 100.0% |
| relevance | 66.7% |
| selection | 100.0% |
| state_tracking | 93.3% |
| stopping | 95.5% |

## Generalization and horizon

| Slice | Score |
|---|---:|
| split:core | 94.8% |
| split:ood | 94.8% |
| expected-calls:0 | 63.5% |
| expected-calls:1 | 100.0% |
| expected-calls:2 | 100.0% |
| expected-calls:3+ | 100.0% |

## Category scores

| Category | Score |
|---|---:|
| arguments | 100.0% |
| planning | 100.0% |
| recovery | 100.0% |
| relevance | 75.7% |
| selection | 100.0% |
| state_tracking | 100.0% |
| stopping | 100.0% |

## Lowest-scoring cases

| Case | Category | Score | Stop reason |
|---|---|---:|---|
| rel_005 | relevance | 11.1% | completed |
| rel_006 | relevance | 55.6% | completed |
| rel_003 | relevance | 87.5% | completed |
