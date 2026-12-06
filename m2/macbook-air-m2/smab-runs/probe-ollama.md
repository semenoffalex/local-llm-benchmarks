# SMAB Framework Adaptation Probe

- Endpoint: `http://127.0.0.1:11434/v1`
- Model: `gemma4:12b-mlx`
- Checks: 4 ok / 8 unsupported / 0 error

## Capability matrix

| Check | Status | Latency | Detail |
|---|---|---:|---|
| `chat_completion` | ✅ ok | 40818 ms | plain chat completion works |
| `native_tools` | ✅ ok | 41402 ms | native tool calling works (parser returned get_weather with valid JSON arguments) |
| `tool_choice_required` | 🚫 unsupported | 31787 ms | tool_choice=required did not force a valid tool call against the no-tool prompt |
| `tool_choice_named` | 🚫 unsupported | 57054 ms | named tool_choice did not pin the requested function |
| `tool_choice_none` | 🚫 unsupported | 25843 ms | tool_choice=none still produced tool_calls |
| `tool_roundtrip` | ✅ ok | 9540 ms | tool-result request produced a valid assistant continuation (chat template compatible) |
| `parallel_tool_calls` | ✅ ok | 41753 ms | 2 tool calls emitted in a single turn |
| `json_object_response_format` | 🚫 unsupported | 88745 ms | response_format accepted but content is not a valid JSON object |
| `structured_outputs_json` | 🚫 unsupported | 41338 ms | vLLM structured_outputs.json accepted but the response does not match the requested schema |
| `legacy_guided_json` | 🚫 unsupported | 45881 ms | legacy guided_json accepted but the response does not match the requested schema |
| `sglang_json_schema` | 🚫 unsupported | 57031 ms | SGLang chat response_format.json_schema accepted but the response does not match the requested schema |
| `llamacpp_response_schema` | 🚫 unsupported | 57834 ms | llama.cpp response_format schema accepted but the response does not match the requested schema |

## Recommended SMAB invocation

```bash
smab run --model gemma4:12b-mlx \
  --base-url http://127.0.0.1:11434/v1 \
  --tool-format native
```

## Notes

- tool_choice=required enforcement was not verified; do not rely on forced tool calling.
- response_format json_object enforcement was not verified; prompt-only JSON runs must omit this parameter.
- No constrained-decoding dialect detected; syntax errors cannot be separated from strategy errors.

