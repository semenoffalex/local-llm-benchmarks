# Small Model Agent Bench Report

- Model: `granite-4.2-3b-Q4_K_M.gguf`
- Tool format: `native`
- Schema variant: `original`
- Cases: 28
- Overall score: **95.8%**
- Perfect-case rate: **89.3%**

## Dimension scores

| Dimension | Score |
|---|---:|
| arguments | 95.7% |
| planning | 88.9% |
| recovery | 75.0% |
| relevance | 100.0% |
| selection | 89.3% |
| state_tracking | 93.3% |
| stopping | 97.6% |

## Generalization and horizon

| Slice | Score |
|---|---:|
| split:core | 93.5% |
| split:ood | 99.4% |
| expected-calls:0 | 100.0% |
| expected-calls:1 | 98.2% |
| expected-calls:2 | 99.1% |
| expected-calls:3+ | 58.3% |

## Category scores

| Category | Score |
|---|---:|
| arguments | 93.0% |
| planning | 100.0% |
| recovery | 77.5% |
| relevance | 100.0% |
| selection | 100.0% |
| state_tracking | 100.0% |
| stopping | 100.0% |

## Lowest-scoring cases

| Case | Category | Score | Stop reason |
|---|---|---:|---|
| recover_003 | recovery | 16.7% | completed |
| arg_003 | arguments | 72.2% | completed |
| recover_002 | recovery | 93.3% | completed |
