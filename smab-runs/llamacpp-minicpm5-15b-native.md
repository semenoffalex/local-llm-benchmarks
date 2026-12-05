# Small Model Agent Bench Report

- Model: `MiniCPM5-15B-A2.5B-Q4_K_M.gguf`
- Tool format: `native`
- Schema variant: `original`
- Cases: 28
- Overall score: **96.9%**
- Perfect-case rate: **92.9%**

## Dimension scores

| Dimension | Score |
|---|---:|
| arguments | 100.0% |
| planning | 100.0% |
| recovery | 100.0% |
| relevance | 83.3% |
| selection | 99.0% |
| state_tracking | 93.3% |
| stopping | 97.6% |

## Generalization and horizon

| Slice | Score |
|---|---:|
| split:core | 94.9% |
| split:ood | 100.0% |
| expected-calls:0 | 80.5% |
| expected-calls:1 | 100.0% |
| expected-calls:2 | 100.0% |
| expected-calls:3+ | 95.2% |

## Category scores

| Category | Score |
|---|---:|
| arguments | 100.0% |
| planning | 97.6% |
| recovery | 100.0% |
| relevance | 87.0% |
| selection | 100.0% |
| state_tracking | 100.0% |
| stopping | 100.0% |

## Lowest-scoring cases

| Case | Category | Score | Stop reason |
|---|---|---:|---|
| rel_005 | relevance | 22.2% | completed |
| plan_002 | planning | 90.5% | completed |
