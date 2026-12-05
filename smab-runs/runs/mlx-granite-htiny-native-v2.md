# Small Model Agent Bench Report

- Model: `hermitdave/Granite-4.0-H-Tiny-MLX-RCO-4.25bpw`
- Tool format: `native`
- Schema variant: `original`
- Cases: 28
- Overall score: **89.4%**
- Perfect-case rate: **75.0%**

## Dimension scores

| Dimension | Score |
|---|---:|
| arguments | 93.5% |
| planning | 94.4% |
| recovery | 100.0% |
| relevance | 50.0% |
| selection | 97.6% |
| state_tracking | 80.0% |
| stopping | 95.8% |

## Generalization and horizon

| Slice | Score |
|---|---:|
| split:core | 90.7% |
| split:ood | 87.3% |
| expected-calls:0 | 50.7% |
| expected-calls:1 | 97.8% |
| expected-calls:2 | 90.5% |
| expected-calls:3+ | 100.0% |

## Category scores

| Category | Score |
|---|---:|
| arguments | 100.0% |
| planning | 88.3% |
| recovery | 95.0% |
| relevance | 67.1% |
| selection | 91.7% |
| state_tracking | 100.0% |
| stopping | 100.0% |

## Lowest-scoring cases

| Case | Category | Score | Stop reason |
|---|---|---:|---|
| rel_005 | relevance | 22.2% | completed |
| rel_003 | relevance | 25.0% | completed |
| plan_001 | planning | 53.3% | completed |
| rel_006 | relevance | 55.6% | completed |
| recover_002 | recovery | 80.0% | completed |
| sel_001 | selection | 83.3% | completed |
| sel_002 | selection | 83.3% | completed |
