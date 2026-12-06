# Small Model Agent Bench Report

- Model: `gpt-oss-20b-Q8_0.gguf`
- Tool format: `native`
- Schema variant: `original`
- Cases: 28
- Overall score: **93.7%**
- Perfect-case rate: **82.1%**

## Dimension scores

| Dimension | Score |
|---|---:|
| arguments | 100.0% |
| planning | 100.0% |
| recovery | 100.0% |
| relevance | 66.7% |
| selection | 99.0% |
| state_tracking | 80.0% |
| stopping | 96.4% |

## Generalization and horizon

| Slice | Score |
|---|---:|
| split:core | 93.5% |
| split:ood | 94.1% |
| expected-calls:0 | 69.5% |
| expected-calls:1 | 100.0% |
| expected-calls:2 | 93.6% |
| expected-calls:3+ | 96.0% |

## Category scores

| Category | Score |
|---|---:|
| arguments | 100.0% |
| planning | 93.8% |
| recovery | 93.0% |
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
| recover_003 | recovery | 92.1% | completed |
