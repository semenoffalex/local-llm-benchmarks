# Small Model Agent Bench Report

- Model: `gemma-4-E2B-it-qat-UD-Q4_K_XL.gguf`
- Tool format: `native`
- Schema variant: `original`
- Cases: 28
- Overall score: **98.8%**
- Perfect-case rate: **89.3%**

## Dimension scores

| Dimension | Score |
|---|---:|
| arguments | 97.8% |
| planning | 100.0% |
| recovery | 100.0% |
| relevance | 100.0% |
| selection | 100.0% |
| state_tracking | 100.0% |
| stopping | 97.9% |

## Generalization and horizon

| Slice | Score |
|---|---:|
| split:core | 100.0% |
| split:ood | 96.9% |
| expected-calls:0 | 96.9% |
| expected-calls:1 | 100.0% |
| expected-calls:2 | 97.0% |
| expected-calls:3+ | 100.0% |

## Category scores

| Category | Score |
|---|---:|
| arguments | 100.0% |
| planning | 100.0% |
| recovery | 97.5% |
| relevance | 97.9% |
| selection | 100.0% |
| state_tracking | 94.5% |
| stopping | 100.0% |

## Lowest-scoring cases

| Case | Category | Score | Stop reason |
|---|---|---:|---|
| rel_003 | relevance | 87.5% | completed |
| state_002 | state_tracking | 88.9% | completed |
| recover_002 | recovery | 90.0% | completed |
