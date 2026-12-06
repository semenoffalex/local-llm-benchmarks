# Small Model Agent Bench Report

- Model: `openbmb/MiniCPM5-2B`
- Tool format: `native`
- Schema variant: `original`
- Cases: 28
- Overall score: **95.1%**
- Perfect-case rate: **89.3%**

## Dimension scores

| Dimension | Score |
|---|---:|
| arguments | 95.7% |
| planning | 100.0% |
| recovery | 87.5% |
| relevance | 100.0% |
| selection | 92.9% |
| state_tracking | 93.3% |
| stopping | 94.0% |

## Generalization and horizon

| Slice | Score |
|---|---:|
| split:core | 95.1% |
| split:ood | 95.2% |
| expected-calls:0 | 100.0% |
| expected-calls:1 | 94.4% |
| expected-calls:2 | 92.4% |
| expected-calls:3+ | 100.0% |

## Category scores

| Category | Score |
|---|---:|
| arguments | 90.3% |
| planning | 100.0% |
| recovery | 86.7% |
| relevance | 100.0% |
| selection | 88.9% |
| state_tracking | 100.0% |
| stopping | 100.0% |

## Lowest-scoring cases

| Case | Category | Score | Stop reason |
|---|---|---:|---|
| recover_004 | recovery | 46.7% | max_turns |
| sel_002 | selection | 55.6% | completed |
| arg_003 | arguments | 61.1% | completed |
