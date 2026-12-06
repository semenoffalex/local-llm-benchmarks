# Small Model Agent Bench Report

- Model: `granite-4.2-8b-Q4_K_M.gguf`
- Tool format: `native`
- Schema variant: `original`
- Cases: 28
- Overall score: **97.8%**
- Perfect-case rate: **92.9%**

## Dimension scores

| Dimension | Score |
|---|---:|
| arguments | 97.1% |
| planning | 94.4% |
| recovery | 81.2% |
| relevance | 100.0% |
| selection | 97.6% |
| state_tracking | 100.0% |
| stopping | 98.8% |

## Generalization and horizon

| Slice | Score |
|---|---:|
| split:core | 98.7% |
| split:ood | 96.5% |
| expected-calls:0 | 100.0% |
| expected-calls:1 | 98.5% |
| expected-calls:2 | 94.5% |
| expected-calls:3+ | 100.0% |

## Category scores

| Category | Score |
|---|---:|
| arguments | 94.5% |
| planning | 100.0% |
| recovery | 90.4% |
| relevance | 100.0% |
| selection | 100.0% |
| state_tracking | 100.0% |
| stopping | 100.0% |

## Lowest-scoring cases

| Case | Category | Score | Stop reason |
|---|---|---:|---|
| recover_004 | recovery | 61.7% | completed |
| arg_003 | arguments | 77.8% | completed |
