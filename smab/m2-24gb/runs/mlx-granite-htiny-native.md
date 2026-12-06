# Small Model Agent Bench Report

- Model: `hermitdave/Granite-4.0-H-Tiny-MLX-RCO-4.25bpw`
- Tool format: `native`
- Schema variant: `original`
- Cases: 28
- Overall score: **53.5%**
- Perfect-case rate: **3.6%**

## Dimension scores

| Dimension | Score |
|---|---:|
| arguments | 9.4% |
| planning | 88.9% |
| recovery | 91.7% |
| relevance | 50.0% |
| selection | 73.5% |
| state_tracking | 46.7% |
| stopping | 75.9% |

## Generalization and horizon

| Slice | Score |
|---|---:|
| split:core | 57.1% |
| split:ood | 48.0% |
| expected-calls:0 | 59.0% |
| expected-calls:1 | 47.0% |
| expected-calls:2 | 55.6% |
| expected-calls:3+ | 84.1% |

## Category scores

| Category | Score |
|---|---:|
| arguments | 45.4% |
| planning | 62.0% |
| recovery | 65.0% |
| relevance | 57.7% |
| selection | 45.7% |
| state_tracking | 41.7% |
| stopping | 49.3% |

## Lowest-scoring cases

| Case | Category | Score | Stop reason |
|---|---|---:|---|
| stop_003 | stopping | 22.2% | completed |
| rel_003 | relevance | 25.0% | completed |
| arg_004 | arguments | 31.8% | completed |
| arg_001 | arguments | 33.3% | completed |
| state_001 | state_tracking | 33.3% | completed |
| sel_003 | selection | 35.6% | completed |
| plan_003 | planning | 37.5% | completed |
| recover_002 | recovery | 40.0% | max_turns |
| sel_002 | selection | 44.5% | completed |
| sel_004 | selection | 47.2% | completed |
