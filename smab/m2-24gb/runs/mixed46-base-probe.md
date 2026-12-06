# SMAB Framework Adaptation Probe

- Endpoint: `http://127.0.0.1:8080/v1`
- Model: `/Users/semenoffalex/Projects/SMAB/models/e2b-text-mixed46`
- Checks: 3 ok / 8 unsupported / 1 error

## Capability matrix

| Check | Status | Latency | Detail |
|---|---|---:|---|
| `chat_completion` | ✅ ok | 26883 ms | plain chat completion works |
| `native_tools` | 🚫 unsupported | 27318 ms | tools accepted but no tool_calls returned; server likely lacks a tool-call parser |
| `tool_choice_required` | 🚫 unsupported | 54745 ms | tool_choice=required did not force a valid tool call against the no-tool prompt |
| `tool_choice_named` | ⚠️ error | 28831 ms | auto control did not select weather; named enforcement is unverified |
| `tool_choice_none` | ✅ ok | 29318 ms | tool_choice=none suppresses tool calls |
| `tool_roundtrip` | ✅ ok | 28885 ms | tool-result request produced a valid assistant continuation (chat template compatible) |
| `parallel_tool_calls` | 🚫 unsupported | 29723 ms | flag accepted but the model emitted a single call; parallel emission is not reliable here |
| `json_object_response_format` | 🚫 unsupported | 59009 ms | response_format accepted but content is not a valid JSON object |
| `structured_outputs_json` | 🚫 unsupported | 30037 ms | vLLM structured_outputs.json accepted but the response does not match the requested schema |
| `legacy_guided_json` | 🚫 unsupported | 30475 ms | legacy guided_json accepted but the response does not match the requested schema |
| `sglang_json_schema` | 🚫 unsupported | 29111 ms | SGLang chat response_format.json_schema accepted but the response does not match the requested schema |
| `llamacpp_response_schema` | 🚫 unsupported | 28087 ms | llama.cpp response_format schema accepted but the response does not match the requested schema |

## Recommended SMAB invocation

```bash
smab run --model /Users/semenoffalex/Projects/SMAB/models/e2b-text-mixed46 \
  --base-url http://127.0.0.1:8080/v1 \
  --tool-format json \
  --extra-body '{"response_format": null}'
```

## Notes

- Usable native tool calling was not observed; consider the JSON protocol after resolving any request errors.
- response_format json_object enforcement was not verified; prompt-only JSON runs must omit this parameter.
- No constrained-decoding dialect detected; syntax errors cannot be separated from strategy errors.

