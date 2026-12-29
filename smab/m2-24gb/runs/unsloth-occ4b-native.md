# Small Model Agent Bench Report

- Model: `occ-ai/OCC-4B-GGUF`
- Tool format: `native`
- Schema variant: `original`
- Cases: 28
- Overall score: **93.5%**
- Perfect-case rate: **85.7%**

## Dimension scores

| Dimension | Score |
|---|---:|
| arguments | 97.8% |
| planning | 100.0% |
| recovery | 100.0% |
| relevance | 66.7% |
| selection | 97.6% |
| state_tracking | 93.3% |
| stopping | 92.9% |

## Generalization and horizon

| Slice | Score |
|---|---:|
| split:core | 96.1% |
| split:ood | 89.4% |
| expected-calls:0 | 63.9% |
| expected-calls:1 | 98.5% |
| expected-calls:2 | 97.6% |
| expected-calls:3+ | 100.0% |

## Category scores

| Category | Score |
|---|---:|
| arguments | 94.5% |
| planning | 100.0% |
| recovery | 95.8% |
| relevance | 75.9% |
| selection | 100.0% |
| state_tracking | 100.0% |
| stopping | 100.0% |

## Lowest-scoring cases

| Case | Category | Score | Stop reason |
|---|---|---:|---|
| rel_006 | relevance | 0.0% | max_turns |
| rel_005 | relevance | 55.6% | completed |
| arg_003 | arguments | 77.8% | completed |
| recover_002 | recovery | 83.3% | completed |
