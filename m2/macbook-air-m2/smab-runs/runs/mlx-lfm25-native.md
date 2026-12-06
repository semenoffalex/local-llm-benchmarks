# Small Model Agent Bench Report

- Model: `LiquidAI/LFM2.5-24B-A2B-MLX-4bit`
- Tool format: `native`
- Schema variant: `original`
- Cases: 28
- Overall score: **96.2%**
- Perfect-case rate: **85.7%**

## Dimension scores

| Dimension | Score |
|---|---:|
| arguments | 97.8% |
| planning | 100.0% |
| recovery | 100.0% |
| relevance | 100.0% |
| selection | 94.0% |
| state_tracking | 93.3% |
| stopping | 93.8% |

## Generalization and horizon

| Slice | Score |
|---|---:|
| split:core | 97.4% |
| split:ood | 94.3% |
| expected-calls:0 | 100.0% |
| expected-calls:1 | 95.8% |
| expected-calls:2 | 93.7% |
| expected-calls:3+ | 100.0% |

## Category scores

| Category | Score |
|---|---:|
| arguments | 100.0% |
| planning | 100.0% |
| recovery | 91.7% |
| relevance | 100.0% |
| selection | 88.9% |
| state_tracking | 94.5% |
| stopping | 95.4% |

## Lowest-scoring cases

| Case | Category | Score | Stop reason |
|---|---|---:|---|
| sel_001 | selection | 55.6% | completed |
| recover_002 | recovery | 66.7% | completed |
| stop_004 | stopping | 81.7% | completed |
| state_002 | state_tracking | 88.9% | completed |
