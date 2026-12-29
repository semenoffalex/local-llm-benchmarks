# Small Model Agent Bench Report

- Model: `occ-ai/OCC-4B-GGUF`
- Tool format: `native`
- Schema variant: `original`
- Cases: 28
- Overall score: **93.8%**
- Perfect-case rate: **85.7%**

## Dimension scores

| Dimension | Score |
|---|---:|
| arguments | 98.6% |
| planning | 100.0% |
| recovery | 100.0% |
| relevance | 83.3% |
| selection | 96.4% |
| state_tracking | 86.7% |
| stopping | 92.3% |

## Generalization and horizon

| Slice | Score |
|---|---:|
| split:core | 94.1% |
| split:ood | 93.3% |
| expected-calls:0 | 75.0% |
| expected-calls:1 | 97.8% |
| expected-calls:2 | 94.3% |
| expected-calls:3+ | 100.0% |

## Category scores

| Category | Score |
|---|---:|
| arguments | 100.0% |
| planning | 100.0% |
| recovery | 90.0% |
| relevance | 83.3% |
| selection | 91.7% |
| state_tracking | 100.0% |
| stopping | 100.0% |

## Lowest-scoring cases

| Case | Category | Score | Stop reason |
|---|---|---:|---|
| rel_005 | relevance | 0.0% | max_turns |
| sel_004 | selection | 66.7% | completed |
| recover_002 | recovery | 66.7% | completed |
| recover_004 | recovery | 93.3% | completed |
