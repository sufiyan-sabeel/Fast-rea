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
- Errors: `-32700` malformed request, `-32601` unknown method, `-32602` bad parameters
  (missing `params`, missing `params.name`, unknown tool, missing `arguments.path`).

## Tools

Every tool takes one argument, `path`, and answers the MCP content envelope with a JSON
document: `{"tool","path","ok","findings":[{"claim","certainty","detail","source","method"}]}`.

| Tool | Implementation |
| --- | --- |
| `inspect_artifact` | identification, ELF64/Mach-O 64/PE headers, sections, imports, debug sections, relocations, strings |
| `analyze_source` | language, lines, imports, declarations, function and type names |
| `analyze_android` | APK inventory, binary `AndroidManifest.xml` (package, version, SDK levels, permissions, components), DEX header |
| `inspect_database` | SQLite header and `sqlite_master` schema: tables, columns, indexes, views, triggers |
| `analyze_network_capture` | HAR: entries, hosts, status distribution |
| `analyze_website` | HTML: title, scripts, stylesheets, URLs, routes, source maps |
| `inspect_project` | path list: files, languages, manifests, configuration |
| `generate_report` | picks the analysis that fits the artifact and renders it |
| `compare_runs` | **not implemented** — one `Unsupported` finding |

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

## Transport

`fast-rea mcp` reads stdin a chunk at a time and answers every complete line as soon as it
arrives, so a client that waits for one response before sending the next request does not
deadlock. Requests are answered in order, one JSON line each; a notification gets no reply;
end of input ends the server.

## Integration test

`tests/mcp_client_test.py` drives the server with the official MCP Python client SDK:

```sh
pip install mcp
python3 tests/mcp_client_test.py ./fast-rea     # 13 checks
```

It covers `initialize`, `tools/list` (nine tools, each with an input schema requiring
`path`), `tools/call` for `inspect_database` and `analyze_source`, an unimplemented tool, an
unreadable path and an unknown tool (JSON-RPC error). CI runs it after the binary is built.
