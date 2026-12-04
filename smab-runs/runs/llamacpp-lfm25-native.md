# Small Model Agent Bench Report

- Model: `lfm25`
- Tool format: `native`
- Schema variant: `original`
- Cases: 28
- Overall score: **94.7%**
- Perfect-case rate: **85.7%**

## Dimension scores

| Dimension | Score |
|---|---:|
| arguments | 97.8% |
| planning | 100.0% |
| recovery | 100.0% |
| relevance | 100.0% |
| selection | 91.0% |
| state_tracking | 86.7% |
| stopping | 91.9% |

## Generalization and horizon

| Slice | Score |
|---|---:|
| split:core | 96.9% |
| split:ood | 91.4% |
| expected-calls:0 | 100.0% |
| expected-calls:1 | 93.7% |
| expected-calls:2 | 94.3% |
| expected-calls:3+ | 93.3% |

## Category scores

| Category | Score |
|---|---:|
| arguments | 100.0% |
| planning | 96.7% |
| recovery | 90.0% |
| relevance | 100.0% |
| selection | 90.3% |
| state_tracking | 100.0% |
| stopping | 86.2% |

## Lowest-scoring cases

| Case | Category | Score | Stop reason |
|---|---|---:|---|
| stop_004 | stopping | 45.0% | completed |
| recover_002 | recovery | 60.0% | max_turns |
| sel_001 | selection | 61.1% | completed |
| plan_002 | planning | 86.7% | completed |
