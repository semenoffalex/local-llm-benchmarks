# SMAB Framework Adaptation Probe

- Endpoint: `http://127.0.0.1:8888/v1`
- Model: `occ-ai/OCC-4B-GGUF`
- Checks: 10 ok / 2 unsupported / 0 error

## Capability matrix

| Check | Status | Latency | Detail |
|---|---|---:|---|
| `chat_completion` | ✅ ok | 449 ms | plain chat completion works |
| `native_tools` | ✅ ok | 4755 ms | native tool calling works (parser returned get_weather with valid JSON arguments) |
| `tool_choice_required` | ✅ ok | 7552 ms | tool_choice=required changed the plain-reply control into valid tool calls |
| `tool_choice_named` | ✅ ok | 12950 ms | named function calling selected get_time despite the weather prompt and auto control |
| `tool_choice_none` | ✅ ok | 21073 ms | tool_choice=none suppresses tool calls |
| `tool_roundtrip` | ✅ ok | 4142 ms | tool-result request produced a valid assistant continuation (chat template compatible) |
| `parallel_tool_calls` | ✅ ok | 7462 ms | 2 tool calls emitted in a single turn |
| `json_object_response_format` | ✅ ok | 6907 ms | response_format json_object changed the non-JSON control into a JSON object |
| `structured_outputs_json` | 🚫 unsupported | 585 ms | vLLM structured_outputs.json accepted but the response does not match the requested schema |
| `legacy_guided_json` | 🚫 unsupported | 608 ms | legacy guided_json accepted but the response does not match the requested schema |
| `sglang_json_schema` | ✅ ok | 16855 ms | SGLang chat response_format.json_schema satisfied every schema rule including a hidden random enum |
| `llamacpp_response_schema` | ✅ ok | 13844 ms | llama.cpp response_format schema satisfied every schema rule including a hidden random enum |

## Recommended SMAB invocation

```bash
smab run --model occ-ai/OCC-4B-GGUF \
  --base-url http://127.0.0.1:8888/v1 \
  --tool-format native \
  --extra-body '{"enable_thinking": false}'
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

- The detected dialect is capability evidence only. Its weather probe schema must never be added to an SMAB benchmark invocation.

