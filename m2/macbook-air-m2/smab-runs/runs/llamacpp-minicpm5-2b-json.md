# Small Model Agent Bench Report

- Model: `MiniCPM5-2B-Q8_0.gguf`
- Tool format: `json`
- Schema variant: `original`
- Cases: 28
- Overall score: **44.5%**
- Perfect-case rate: **7.1%**

## Dimension scores

| Dimension | Score |
|---|---:|
| arguments | 17.4% |
| planning | 53.7% |
| recovery | 25.0% |
| relevance | 66.7% |
| selection | 21.6% |
| state_tracking | 33.3% |
| stopping | 73.0% |

## Generalization and horizon

| Slice | Score |
|---|---:|
| split:core | 43.8% |
| split:ood | 45.6% |
| expected-calls:0 | 84.7% |
| expected-calls:1 | 29.7% |
| expected-calls:2 | 52.7% |
| expected-calls:3+ | 47.2% |

## Category scores

| Category | Score |
|---|---:|
| arguments | 30.6% |
| planning | 56.0% |
| recovery | 37.6% |
| relevance | 62.0% |
| selection | 38.2% |
| state_tracking | 55.5% |
| stopping | 28.6% |

## Lowest-scoring cases

| Case | Category | Score | Stop reason |
|---|---|---:|---|
| plan_004 | planning | 13.3% | protocol_error |
| recover_001 | recovery | 13.3% | protocol_error |
| recover_004 | recovery | 13.3% | protocol_error |
| rel_002 | relevance | 16.7% | protocol_error |
| rel_004 | relevance | 16.7% | protocol_error |
| stop_002 | stopping | 18.8% | completed |
| sel_003 | selection | 22.2% | protocol_error |
| arg_004 | arguments | 22.2% | protocol_error |
| state_001 | state_tracking | 22.2% | protocol_error |
| stop_003 | stopping | 22.2% | protocol_error |
