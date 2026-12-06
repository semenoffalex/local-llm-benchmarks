# Small Model Agent Bench Report

- Model: `/Users/semenoffalex/Projects/SMAB/models/e2b-text-mixed46`
- Tool format: `native`
- Schema variant: `original`
- Cases: 28
- Overall score: **39.0%**
- Perfect-case rate: **10.7%**

## Dimension scores

| Dimension | Score |
|---|---:|
| arguments | 0.0% |
| planning | 0.0% |
| recovery | 0.0% |
| relevance | 66.7% |
| selection | 0.0% |
| state_tracking | 13.3% |
| stopping | 98.4% |

## Generalization and horizon

| Slice | Score |
|---|---:|
| split:core | 37.0% |
| split:ood | 42.1% |
| expected-calls:0 | 91.7% |
| expected-calls:1 | 35.4% |
| expected-calls:2 | 22.6% |
| expected-calls:3+ | 18.3% |

## Category scores

| Category | Score |
|---|---:|
| arguments | 41.7% |
| planning | 21.2% |
| recovery | 19.2% |
| relevance | 69.4% |
| selection | 33.3% |
| state_tracking | 33.3% |
| stopping | 36.8% |

## Lowest-scoring cases

| Case | Category | Score | Stop reason |
|---|---|---:|---|
| recover_003 | recovery | 16.7% | completed |
| stop_002 | stopping | 18.8% | completed |
| plan_001 | planning | 20.0% | completed |
| plan_002 | planning | 20.0% | completed |
| plan_004 | planning | 20.0% | completed |
| recover_001 | recovery | 20.0% | completed |
| recover_002 | recovery | 20.0% | completed |
| recover_004 | recovery | 20.0% | completed |
| rel_002 | relevance | 25.0% | completed |
| rel_004 | relevance | 25.0% | completed |
