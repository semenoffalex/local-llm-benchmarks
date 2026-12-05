# Small Model Agent Bench Report

- Model: `granite-4.0-h-tiny-Q4_K_M.gguf`
- Tool format: `native`
- Schema variant: `original`
- Cases: 28
- Overall score: **87.1%**
- Perfect-case rate: **75.0%**

## Dimension scores

| Dimension | Score |
|---|---:|
| arguments | 94.2% |
| planning | 88.9% |
| recovery | 83.3% |
| relevance | 50.0% |
| selection | 97.6% |
| state_tracking | 66.7% |
| stopping | 95.8% |

## Generalization and horizon

| Slice | Score |
|---|---:|
| split:core | 88.9% |
| split:ood | 84.3% |
| expected-calls:0 | 42.4% |
| expected-calls:1 | 99.3% |
| expected-calls:2 | 82.9% |
| expected-calls:3+ | 100.0% |

## Category scores

| Category | Score |
|---|---:|
| arguments | 97.2% |
| planning | 88.3% |
| recovery | 81.7% |
| relevance | 61.6% |
| selection | 100.0% |
| state_tracking | 100.0% |
| stopping | 100.0% |

## Lowest-scoring cases

| Case | Category | Score | Stop reason |
|---|---|---:|---|
| rel_005 | relevance | 22.2% | completed |
| rel_006 | relevance | 22.2% | completed |
| rel_003 | relevance | 25.0% | completed |
| recover_001 | recovery | 46.7% | completed |
| plan_001 | planning | 53.3% | completed |
| recover_002 | recovery | 80.0% | completed |
| arg_003 | arguments | 88.9% | completed |
