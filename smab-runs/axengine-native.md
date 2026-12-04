# Small Model Agent Bench Report

- Model: `gemma-4-12b-it-assistant-mtp`
- Tool format: `native`
- Schema variant: `original`
- Cases: 28
- Overall score: **60.8%**
- Perfect-case rate: **42.9%**

## Dimension scores

| Dimension | Score |
|---|---:|
| arguments | 39.1% |
| planning | 33.3% |
| recovery | 50.0% |
| relevance | 66.7% |
| selection | 21.4% |
| state_tracking | 53.3% |
| stopping | 97.9% |

## Generalization and horizon

| Slice | Score |
|---|---:|
| split:core | 52.3% |
| split:ood | 73.8% |
| expected-calls:0 | 91.7% |
| expected-calls:1 | 60.0% |
| expected-calls:2 | 56.9% |
| expected-calls:3+ | 18.3% |

## Category scores

| Category | Score |
|---|---:|
| arguments | 70.8% |
| planning | 41.2% |
| recovery | 59.2% |
| relevance | 69.4% |
| selection | 30.6% |
| state_tracking | 66.7% |
| stopping | 85.9% |

## Lowest-scoring cases

| Case | Category | Score | Stop reason |
|---|---|---:|---|
| recover_003 | recovery | 16.7% | completed |
| plan_001 | planning | 20.0% | completed |
| plan_002 | planning | 20.0% | completed |
| recover_004 | recovery | 20.0% | completed |
| sel_003 | selection | 22.2% | completed |
| rel_002 | relevance | 25.0% | completed |
| rel_004 | relevance | 25.0% | completed |
| plan_003 | planning | 25.0% | completed |
| sel_001 | selection | 33.3% | completed |
| sel_002 | selection | 33.3% | completed |
