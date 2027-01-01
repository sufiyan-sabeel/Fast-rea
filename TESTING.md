# Testing

```sh
blood check .                # type and ownership check of the whole package
blood test --engine vm .     # 76 tests, no native build needed
blood test .                 # the same 76 tests on the native engine (needs Clang)
```

The `--engine vm` engine runs the tests in Blood's BIR VM, so the suite runs on a machine
without Clang. Every test is pure: it builds its fixture bytes in the test itself.

| Module | Tests | Covers |
| --- | --- | --- |
| `core/bytes.blood` | 5 | bounds-checked reads, hex, `cstr`, FNV-1a |
| `core/json.blood` | 2 | JSON escaping, object/array joining |
| `evidence/model.blood` | 2 | constructors, certainty counting, source and method stamping |
| `artifacts/identify.blood` | 5 | ELF, PE, Mach-O vs Java, text/data fallback, SQLite |
| `artifacts/zip.blood` | 3 | stored entry, truncated/non-ZIP refusal, directory entries |
| `analysis/native.blood` | 6 | ELF64 header summary, truncated refusal, non-native input, name tables, ELF symbol table, refusals |
| `analysis/android.blood` | 4 | APK inventory, name classification, unreadable container, DEX header |
| `analysis/axml.blood` | 3 | binary manifest: package, version, SDK, permissions, components; refusals |
| `analysis/sqlite.blood` | 10 | header validation, schema walk, columns, varint, local payload formula, overflow-chain read, broken/truncated chain refusal |
| `analysis/har.blood` | 3 | requests, hosts, statuses, times; refusals; URL split |
| `analysis/html.blood` | 3 | scripts, stylesheets, routes, source maps, empty document |
| `analysis/strings.blood` | 3 | extraction, sample cap, binary-only input |
| `analysis/source.blood` | 4 | TypeScript scan, Blood scan, import targets, unknown extension |
| `analysis/project.blood` | 2 | classification, base names, noise directories |
| `analysis/tools.blood` | 12 | every tool, method stamping, report dispatch, symbol findings, dependency findings, unsupported, JSON |
| `reports/markdown.blood` | 2 | Markdown table escaping, method column, JSON result |
| `providers/registry.blood` | 2 | availability flags, registry JSON |
| `mcp/server.blood` | 5 | initialize, tools/list, tools/call, unreadable path, errors |
| `cli/main.blood` | 2 | help text, version/doctor text |

Total: 76 tests.

## MCP integration test

`tests/mcp_client_test.py` connects the official MCP Python client SDK to `fast-rea mcp` over
stdio and runs the handshake end to end (initialize, tools/list, tools/call, an unimplemented
tool, an unreadable path, an unknown tool). It needs the built binary and `pip install mcp`:

```sh
python3 tests/mcp_client_test.py ./fast-rea     # 13 checks
```

CI runs it in the `build` job after the binary is built.

## Fixtures

All fixtures are synthetic and built in code: a 64-byte ELF64 header
(`analysis.elf64_header_fixture`), a stored ZIP archive (`artifacts.stored_zip_fixture`), a
one-page SQLite database (`analysis.sqlite_fixture`), a binary `AndroidManifest.xml`
(`analysis.axml_fixture`), short HAR, HTML and source strings. No real binary and no user
file is checked in.

## Build verification

Built and run on Debian 12 (x86-64) with the Blood 0.0.30 toolchain and Clang 18.1.8:

```sh
BLOOD_CC=<clang> blood build . -o fast-rea     # ok: built fastrea.cli.main -> fast-rea
blood test .                                   # 76 picked, 76 passed, 0 failed
./fast-rea --version
./fast-rea inspect /usr/bin/true               # ELF: headers, sections, imports, strings
./fast-rea inspect data.db                     # SQLite: header + schema
./fast-rea inspect capture.har                 # HAR: hosts, statuses
./fast-rea inspect index.html                  # HTML: title, assets, routes
./fast-rea project .                           # directory inventory
./fast-rea --json inspect data.db
./fast-rea report index.html -o report.md
echo '{"jsonrpc":"2.0","id":1,"method":"tools/list"}' | ./fast-rea mcp
```

## What is not tested

- Real-world binaries beyond `/usr/bin/true` and the synthetic fixtures.
- Windows and macOS hosts: the build was verified on Linux x86-64 only.
- The `mcp` verb is exercised with JSON-RPC lines on stdin; no MCP client has been connected.
- Deflate-compressed APK entries were not exercised by a fixture (the reader uses
  `std.compress.deflate.inflate_raw`).
