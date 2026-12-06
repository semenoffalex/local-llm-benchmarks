# Small Model Agent Bench Report

- Model: `/Users/semenoffalex/.cache/huggingface/hub/models--openbmb--MiniCPM5-2B-GGUF/snapshots/8ad02b786ab81e33d465e1c80562640c55ab2877/MiniCPM5-2B-Q8_0.gguf`
- Tool format: `native`
- Schema variant: `original`
- Cases: 28
- Overall score: **94.6%**
- Perfect-case rate: **85.7%**

## Dimension scores

| Dimension | Score |
|---|---:|
| arguments | 92.8% |
| planning | 100.0% |
| recovery | 93.8% |
| relevance | 100.0% |
| selection | 92.9% |
| state_tracking | 93.3% |
| stopping | 96.4% |

## Generalization and horizon

| Slice | Score |
|---|---:|
| split:core | 93.1% |
| split:ood | 96.8% |
| expected-calls:0 | 100.0% |
| expected-calls:1 | 92.2% |
| expected-calls:2 | 95.0% |
| expected-calls:3+ | 100.0% |

## Category scores

| Category | Score |
|---|---:|
| arguments | 90.3% |
| planning | 100.0% |
| recovery | 91.2% |
| relevance | 100.0% |
| selection | 88.9% |
| state_tracking | 100.0% |
| stopping | 91.7% |

## Lowest-scoring cases

| Case | Category | Score | Stop reason |
|---|---|---:|---|
| sel_002 | selection | 55.6% | completed |
| arg_003 | arguments | 61.1% | completed |
| recover_004 | recovery | 65.0% | completed |
| stop_001 | stopping | 66.7% | completed |
