# SMAB Framework Adaptation Probe

- Endpoint: `http://127.0.0.1:8080/v1`
- Model: `/Users/semenoffalex/Projects/SMAB/models/e2b-text-mixed46-chat`
- Checks: 2 ok / 9 unsupported / 1 error

## Capability matrix

| Check | Status | Latency | Detail |
|---|---|---:|---|
| `chat_completion` | ✅ ok | 17900 ms | plain chat completion works |
| `native_tools` | 🚫 unsupported | 23396 ms | tools accepted but no tool_calls returned; server likely lacks a tool-call parser |
| `tool_choice_required` | 🚫 unsupported | 43661 ms | tool_choice=required did not force a valid tool call against the no-tool prompt |
| `tool_choice_named` | ⚠️ error | 20110 ms | auto control did not select weather; named enforcement is unverified |
| `tool_choice_none` | ✅ ok | 19127 ms | tool_choice=none suppresses tool calls |
| `tool_roundtrip` | 🚫 unsupported | 19733 ms | tool-result request returned no valid assistant continuation |
| `parallel_tool_calls` | 🚫 unsupported | 18784 ms | flag accepted but the model emitted a single call; parallel emission is not reliable here |
| `json_object_response_format` | 🚫 unsupported | 43649 ms | response_format accepted but content is not a valid JSON object |
| `structured_outputs_json` | 🚫 unsupported | 24307 ms | vLLM structured_outputs.json accepted but the response does not match the requested schema |
| `legacy_guided_json` | 🚫 unsupported | 20055 ms | legacy guided_json accepted but the response does not match the requested schema |
| `sglang_json_schema` | 🚫 unsupported | 19816 ms | SGLang chat response_format.json_schema accepted but the response does not match the requested schema |
| `llamacpp_response_schema` | 🚫 unsupported | 18909 ms | llama.cpp response_format schema accepted but the response does not match the requested schema |

## Recommended SMAB invocation

```bash
smab run --model /Users/semenoffalex/Projects/SMAB/models/e2b-text-mixed46-chat \
  --base-url http://127.0.0.1:8080/v1 \
  --tool-format json \
  --extra-body '{"response_format": null}'
```

## Notes

- Usable native tool calling was not observed; consider the JSON protocol after resolving any request errors.
- response_format json_object enforcement was not verified; prompt-only JSON runs must omit this parameter.
- No constrained-decoding dialect detected; syntax errors cannot be separated from strategy errors.

