# Testing

```sh
blood check .                # type and ownership check of the whole package
blood test --engine vm .     # 42 tests, no native build needed
blood test .                 # native run, needs Clang
```

The `--engine vm` engine runs the tests in Blood's BIR VM, so the suite runs on a machine
without Clang. Every test here is pure: it builds its fixture bytes in the test itself.

| Module | Tests |
| --- | --- |
| `core/bytes.blood` | 5 — bounds-checked reads, hex, `cstr`, FNV-1a |
| `core/json.blood` | 2 — JSON escaping, object/array joining |
| `evidence/model.blood` | 2 — constructors, certainty counting |
| `artifacts/identify.blood` | 5 — ELF, PE, Mach-O vs Java, text/data fallback, SQLite |
| `artifacts/zip.blood` | 3 — stored entry, truncated/non-ZIP refusal, directory entries |
| `analysis/native.blood` | 4 — ELF64 header summary, truncated refusal, non-native input, name tables |
| `analysis/android.blood` | 3 — APK inventory, name classification, unreadable container |
| `analysis/source.blood` | 3 — TypeScript scan, Blood scan, unknown extension |
| `analysis/tools.blood` | 4 — inspect_artifact, analyze_source, unsupported tool, run_json |
| `reports/markdown.blood` | 2 — Markdown table escaping, JSON result |
| `providers/registry.blood` | 2 — availability flags, registry JSON |
| `mcp/server.blood` | 5 — initialize, tools/list, tools/call, unreadable path, errors |
| `cli/main.blood` | 2 — help text, version/doctor text |

## Fixtures

All fixtures are synthetic and built in code: a 64-byte ELF64 header
(`analysis.elf64_header_fixture`), a stored ZIP archive (`artifacts.stored_zip_fixture`),
short source files as strings. No real binary, no malware sample and no user file is
checked in.

## Build verification

The binary was built and run on Debian 12 (x86-64) with the Blood 0.0.30 toolchain and
Clang 18.1.8:

```sh
BLOOD_CC=<clang> blood build . -o fast-rea     # ok: built fastrea.cli.main -> fast-rea
blood test .                                   # 42 picked, 42 passed, 0 failed (native engine)
./fast-rea --version                           # fast-rea 0.1.0 (Blood implementation, ...)
./fast-rea --help
./fast-rea providers
./fast-rea doctor
./fast-rea inspect /usr/bin/true               # the transcript in docs/assets/cli-screenshot.png
echo '{"jsonrpc":"2.0","id":1,"method":"tools/list"}' | ./fast-rea mcp
```

The binary is 375 200 bytes. `fast-rea inspect /usr/bin/true` reports 8 findings (7 observed,
1 unsupported) on the real 35 664-byte ELF binary.

Two defects were found by running the built binary and fixed in the same change: two
findings interpolated the whole `NativeSummary` instead of `${s.format}`, and the MCP
`inputSchema` nested `{"path":{"path":{...}}}`.

## What is not tested

- Real-world binaries beyond `/usr/bin/true` and the synthetic fixtures.
- Windows and macOS hosts: the build was verified on Linux x86-64 only.
- The `mcp` verb is exercised with one JSON-RPC line at a time; no MCP client has been
  connected to it.
