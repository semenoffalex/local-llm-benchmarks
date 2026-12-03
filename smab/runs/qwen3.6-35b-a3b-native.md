# Small Model Agent Bench Report

- Model: `qwen3.6-35b-a3b`
- Tool format: `native`
- Schema variant: `original`
- Cases: 28
- Overall score: **95.9%**
- Perfect-case rate: **92.9%**

## Dimension scores

| Dimension | Score |
|---|---:|
| arguments | 97.1% |
| planning | 94.4% |
| recovery | 81.2% |
| relevance | 83.3% |
| selection | 100.0% |
| state_tracking | 93.3% |
| stopping | 98.8% |

## Generalization and horizon

| Slice | Score |
|---|---:|
| split:core | 95.4% |
| split:ood | 96.5% |
| expected-calls:0 | 80.5% |
| expected-calls:1 | 100.0% |
| expected-calls:2 | 94.5% |
| expected-calls:3+ | 100.0% |

## Category scores

| Category | Score |
|---|---:|
| arguments | 100.0% |
| planning | 100.0% |
| recovery | 90.4% |
| relevance | 87.0% |
| selection | 100.0% |
| state_tracking | 100.0% |
| stopping | 100.0% |

## Lowest-scoring cases

| Case | Category | Score | Stop reason |
|---|---|---:|---|
| rel_005 | relevance | 22.2% | completed |
| recover_004 | recovery | 61.7% | completed |
