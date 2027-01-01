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

## What is not tested

- The native binary itself: this build was verified with `blood check` and
  `blood test --engine vm`; a Clang build could not be produced in the environment where
  the code was written, so the CLI has not been run end to end.
- Real-world binaries beyond the synthetic headers.
