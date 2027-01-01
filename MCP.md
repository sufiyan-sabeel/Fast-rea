# MCP server

Fast-rea speaks the Model Context Protocol over JSON-RPC 2.0. The protocol layer is pure
(`fastrea.mcp.handle`), so it is tested without a transport; the `mcp` CLI verb supplies
stdin/stdout.

```sh
fast-rea mcp        # newline-delimited JSON-RPC on stdin, answers on stdout
```

## Protocol

- Protocol revision: `2025-06-18` (reported in `initialize`).
- Methods: `initialize`, `ping`, `tools/list`, `tools/call`.
- Notifications (`notifications/*`) get no response.
- Errors: `-32700` malformed request, `-32601` unknown method, `-32602` bad parameters.

## Tools

Every tool takes one argument, `path`, and answers the MCP content envelope with a JSON
document: `{"tool","path","ok","findings":[{"claim","certainty","detail"}]}`.

| Tool | Implemented |
| --- | --- |
| `inspect_artifact` | yes — identification, headers, sections, imports |
| `analyze_source` | yes — language, lines, imports, declarations |
| `analyze_android` | yes — APK inventory |
| `generate_report` | yes — the same findings, as a report payload |
| `inspect_project` | no — `Unsupported` finding |
| `analyze_website` | no — `Unsupported` finding |
| `inspect_database` | no — `Unsupported` finding |
| `analyze_network_capture` | no — `Unsupported` finding |
| `compare_runs` | no — `Unsupported` finding |

## Example

```json
{"jsonrpc":"2.0","id":1,"method":"tools/call",
 "params":{"name":"analyze_source","arguments":{"path":"app/main.py"}}}
```

```json
{"jsonrpc":"2.0","id":1,"result":{"content":[{"type":"text","text":"{\"tool\":\"analyze_source\",...,\"findings\":[...]}"}]}}
```

An unreadable path answers a normal result whose finding is `Unsupported` ("artifact not
read"), not a protocol error: the request was valid, the answer is that nothing could be
observed.
