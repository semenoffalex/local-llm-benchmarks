# Small Model Agent Bench Report

- Model: `gpt-oss-20b`
- Tool format: `native`
- Schema variant: `original`
- Cases: 28
- Overall score: **93.4%**
- Perfect-case rate: **82.1%**

## Dimension scores

| Dimension | Score |
|---|---:|
| arguments | 100.0% |
| planning | 100.0% |
| recovery | 100.0% |
| relevance | 66.7% |
| selection | 100.0% |
| state_tracking | 73.3% |
| stopping | 97.6% |

## Generalization and horizon

| Slice | Score |
|---|---:|
| split:core | 93.0% |
| split:ood | 94.1% |
| expected-calls:0 | 69.5% |
| expected-calls:1 | 100.0% |
| expected-calls:2 | 93.6% |
| expected-calls:3+ | 91.7% |

## Category scores

| Category | Score |
|---|---:|
| arguments | 100.0% |
| planning | 93.8% |
| recovery | 90.8% |
| relevance | 79.6% |
| selection | 100.0% |
| state_tracking | 100.0% |
| stopping | 100.0% |

## Lowest-scoring cases

| Case | Category | Score | Stop reason |
|---|---|---:|---|
| rel_005 | relevance | 22.2% | completed |
| rel_006 | relevance | 55.6% | completed |
| plan_003 | planning | 75.0% | completed |
| recover_002 | recovery | 80.0% | completed |
| recover_003 | recovery | 83.3% | completed |
