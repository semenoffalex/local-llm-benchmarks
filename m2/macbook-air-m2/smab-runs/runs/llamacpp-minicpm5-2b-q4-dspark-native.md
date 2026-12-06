# Small Model Agent Bench Report

- Model: `/Users/semenoffalex/Projects/SMAB/models/MiniCPM5-2B-Q4/MiniCPM5-2B-Q4_K_M.gguf`
- Tool format: `native`
- Schema variant: `original`
- Cases: 28
- Overall score: **87.4%**
- Perfect-case rate: **71.4%**

## Dimension scores

| Dimension | Score |
|---|---:|
| arguments | 89.1% |
| planning | 100.0% |
| recovery | 93.8% |
| relevance | 100.0% |
| selection | 81.9% |
| state_tracking | 86.7% |
| stopping | 86.9% |

## Generalization and horizon

| Slice | Score |
|---|---:|
| split:core | 83.3% |
| split:ood | 93.8% |
| expected-calls:0 | 91.7% |
| expected-calls:1 | 81.7% |
| expected-calls:2 | 95.0% |
| expected-calls:3+ | 95.2% |

## Category scores

| Category | Score |
|---|---:|
| arguments | 74.1% |
| planning | 97.6% |
| recovery | 91.2% |
| relevance | 94.4% |
| selection | 69.9% |
| state_tracking | 100.0% |
| stopping | 87.5% |

## Lowest-scoring cases

| Case | Category | Score | Stop reason |
|---|---|---:|---|
| sel_001 | selection | 24.1% | max_turns |
| arg_003 | arguments | 29.6% | max_turns |
| stop_001 | stopping | 50.0% | completed |
| sel_002 | selection | 55.6% | completed |
| recover_004 | recovery | 65.0% | completed |
| rel_005 | relevance | 66.7% | completed |
| arg_004 | arguments | 66.7% | completed |
| plan_002 | planning | 90.5% | completed |
