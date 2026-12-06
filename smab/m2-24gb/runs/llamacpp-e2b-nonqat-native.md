# Small Model Agent Bench Report

- Model: `gemma-4-e2b-nonqat`
- Tool format: `native`
- Schema variant: `original`
- Cases: 28
- Overall score: **93.1%**
- Perfect-case rate: **78.6%**

## Dimension scores

| Dimension | Score |
|---|---:|
| arguments | 89.9% |
| planning | 94.4% |
| recovery | 83.3% |
| relevance | 83.3% |
| selection | 92.9% |
| state_tracking | 86.7% |
| stopping | 97.9% |

## Generalization and horizon

| Slice | Score |
|---|---:|
| split:core | 95.9% |
| split:ood | 88.7% |
| expected-calls:0 | 100.0% |
| expected-calls:1 | 92.6% |
| expected-calls:2 | 88.1% |
| expected-calls:3+ | 100.0% |

## Category scores

| Category | Score |
|---|---:|
| arguments | 97.2% |
| planning | 100.0% |
| recovery | 79.2% |
| relevance | 87.5% |
| selection | 97.9% |
| state_tracking | 100.0% |
| stopping | 95.8% |

## Lowest-scoring cases

| Case | Category | Score | Stop reason |
|---|---|---:|---|
| rel_004 | relevance | 25.0% | completed |
| recover_001 | recovery | 46.7% | completed |
| recover_002 | recovery | 70.0% | completed |
| stop_001 | stopping | 83.3% | completed |
| arg_004 | arguments | 88.9% | completed |
| sel_004 | selection | 91.7% | completed |
