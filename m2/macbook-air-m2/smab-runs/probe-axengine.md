# SMAB Framework Adaptation Probe

- Endpoint: `http://127.0.0.1:31418/v1`
- Model: `gemma-4-12b-it-assistant-mtp`
- Checks: 4 ok / 5 unsupported / 3 error

## Capability matrix

| Check | Status | Latency | Detail |
|---|---|---:|---|
| `chat_completion` | ✅ ok | 1539 ms | plain chat completion works |
| `native_tools` | ✅ ok | 15061 ms | native tool calling works (parser returned get_weather with valid JSON arguments) |
| `tool_choice_required` | 🚫 unsupported | 7393 ms | tool_choice=required did not force a valid tool call against the no-tool prompt |
| `tool_choice_named` | 🚫 unsupported | 25591 ms | named tool_choice did not pin the requested function |
| `tool_choice_none` | 🚫 unsupported | 7803 ms | tool_choice=none returned no valid assistant reply |
| `tool_roundtrip` | ✅ ok | 16345 ms | tool-result request produced a valid assistant continuation (chat template compatible) |
| `parallel_tool_calls` | ✅ ok | 23498 ms | 2 tool calls emitted in a single turn |
| `json_object_response_format` | ⚠️ error | 6457 ms | endpoint rejected the request (HTTP 502): model output did not satisfy response_format: expected value at line 1 column 1 |
| `structured_outputs_json` | 🚫 unsupported | 2668 ms | vLLM structured_outputs.json accepted but the response does not match the requested schema |
| `legacy_guided_json` | 🚫 unsupported | 2854 ms | legacy guided_json accepted but the response does not match the requested schema |
| `sglang_json_schema` | ⚠️ error | 2764 ms | endpoint rejected the request (HTTP 502): model output did not satisfy response_format: expected value at line 1 column 1 |
| `llamacpp_response_schema` | ⚠️ error | 2791 ms | endpoint rejected the request (HTTP 502): model output did not satisfy response_format: expected value at line 1 column 1 |

## Recommended SMAB invocation

```bash
smab run --model gemma-4-12b-it-assistant-mtp \
  --base-url http://127.0.0.1:31418/v1 \
  --tool-format native
```

## Notes

- tool_choice=required enforcement was not verified; do not rely on forced tool calling.
- response_format json_object is inconclusive; resolve request errors or retry the control comparison before choosing a JSON configuration.
- No constrained-decoding dialect detected; syntax errors cannot be separated from strategy errors.

