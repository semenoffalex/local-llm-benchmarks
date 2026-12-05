# Small Model Agent Bench Report

- Model: `gemma-4-E2B-it-qat-UD-Q4_K_XL.gguf`
- Tool format: `native`
- Schema variant: `original`
- Cases: 28
- Overall score: **97.6%**
- Perfect-case rate: **85.7%**

## Dimension scores

| Dimension | Score |
|---|---:|
| arguments | 96.4% |
| planning | 100.0% |
| recovery | 100.0% |
| relevance | 100.0% |
| selection | 100.0% |
| state_tracking | 93.3% |
| stopping | 97.9% |

## Generalization and horizon

| Slice | Score |
|---|---:|
| split:core | 99.0% |
| split:ood | 95.5% |
| expected-calls:0 | 100.0% |
| expected-calls:1 | 97.6% |
| expected-calls:2 | 95.7% |
| expected-calls:3+ | 100.0% |

## Category scores

| Category | Score |
|---|---:|
| arguments | 97.2% |
| planning | 100.0% |
| recovery | 92.5% |
| relevance | 100.0% |
| selection | 97.9% |
| state_tracking | 100.0% |
| stopping | 95.8% |

## Lowest-scoring cases

| Case | Category | Score | Stop reason |
|---|---|---:|---|
| recover_002 | recovery | 70.0% | completed |
| stop_001 | stopping | 83.3% | completed |
| arg_004 | arguments | 88.9% | completed |
| sel_004 | selection | 91.7% | completed |
