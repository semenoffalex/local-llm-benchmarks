# SMAB Framework Adaptation Probe

- Endpoint: `http://127.0.0.1:8080/v1`
- Model: `gemma-4-26b-a4b`
- Checks: 8 ok / 4 unsupported / 0 error

## Capability matrix

| Check | Status | Latency | Detail |
|---|---|---:|---|
| `chat_completion` | ✅ ok | 3009 ms | plain chat completion works |
| `native_tools` | ✅ ok | 6032 ms | native tool calling works (parser returned get_weather with valid JSON arguments) |
| `tool_choice_required` | 🚫 unsupported | 16087 ms | tool_choice=required did not force a valid tool call against the no-tool prompt |
| `tool_choice_named` | 🚫 unsupported | 14468 ms | named tool_choice did not pin the requested function |
| `tool_choice_none` | ✅ ok | 6457 ms | tool_choice=none suppresses tool calls |
| `tool_roundtrip` | ✅ ok | 7432 ms | tool-result request produced a valid assistant continuation (chat template compatible) |
| `parallel_tool_calls` | ✅ ok | 8409 ms | 2 tool calls emitted in a single turn |
| `json_object_response_format` | ✅ ok | 8998 ms | response_format json_object changed the non-JSON control into a JSON object |
| `structured_outputs_json` | 🚫 unsupported | 3903 ms | vLLM structured_outputs.json accepted but the response does not match the requested schema |
| `legacy_guided_json` | 🚫 unsupported | 3668 ms | legacy guided_json accepted but the response does not match the requested schema |
| `sglang_json_schema` | ✅ ok | 15713 ms | SGLang chat response_format.json_schema satisfied every schema rule including a hidden random enum |
| `llamacpp_response_schema` | ✅ ok | 14719 ms | llama.cpp response_format schema satisfied every schema rule including a hidden random enum |

## Recommended SMAB invocation

```bash
smab run --model gemma-4-26b-a4b \
  --base-url http://127.0.0.1:8080/v1 \
  --tool-format native
```

## Observed constrained-decoding dialect

Detected `sglang-json-schema`. The following is a probe example only; do not add its schema to `smab run`.

```json
{
  "response_format": {
    "type": "json_schema",
    "json_schema": {
      "name": "smab_probe",
      "schema": {
        "type": "object",
        "properties": {
          "city": {
            "type": "string"
          },
          "high_c": {
            "type": "number"
          }
        },
        "required": [
          "city",
          "high_c"
        ],
        "additionalProperties": false
      }
    }
  }
}
```

## Notes

- tool_choice=required enforcement was not verified; do not rely on forced tool calling.
- The detected dialect is capability evidence only. Its weather probe schema must never be added to an SMAB benchmark invocation.

