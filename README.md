<div align="center">

<img src="docs/assets/banner.svg" alt="Fast-rea — reverse-engineering analysis, written in Blood" width="820">

**Reverse-engineering analysis, written in Blood.**

[![ci](https://github.com/sufiyan-sabeel/Fast-rea/actions/workflows/ci.yml/badge.svg?branch=fast-rea)](https://github.com/sufiyan-sabeel/Fast-rea/actions/workflows/ci.yml)
[![license: MIT](https://img.shields.io/badge/license-MIT-3b82f6)](LICENSE)
[![tests: 42 passing](https://img.shields.io/badge/tests-76%20passing-2ea043)](#testing)
![implementation: Blood 0.0.30](https://img.shields.io/badge/implementation-Blood%200.0.30-1f6feb)
![MCP: 2025-06-18](https://img.shields.io/badge/MCP-2025--06--18-8b5cf6)

[Quick start](#quick-start) · [What works](#what-works) · [Architecture](#architecture) · [Documentation](#documentation) · [Differences from REA](#differences-from-rea)

</div>

Fast-rea is an independent reimplementation of the [REA](https://github.com/morluto/rea)
reverse-engineering agent in the [Blood](https://github.com/anomalyco/blood) programming
language. Point it at an artifact — a native executable, an Android package, a source file —
and it answers with findings that say how far each one can be trusted: **observed**,
**derived**, **hypothesis** or **unsupported**.

One pure analysis engine, two edges over it: a **CLI** and an **MCP server**.

<img src="docs/assets/cli-screenshot.png" alt="fast-rea inspect /usr/bin/true — a Markdown table of findings with a certainty per row" width="900">

<sub><code>fast-rea inspect /usr/bin/true</code> — the real output of the built binary: seven observed
findings and one unsupported, each with the evidence behind it.</sub>


## Quick start

```sh
# Blood 0.0.30 toolchain
curl -fsSL https://blood-lang.org/install.sh | sh
export PATH="$HOME/.blood/bin:$PATH"

# check and test — no native build needed
blood check .
blood test --engine vm .          # 76 tests

# build the binary (needs Clang 16+, Clang 18+ on AArch64)
blood build . -o fast-rea
```

```sh
fast-rea --help
fast-rea inspect ./some-binary
fast-rea report ./some.apk > report.md
fast-rea providers
fast-rea doctor
fast-rea mcp                      # MCP server on stdin/stdout
```

Fast-rea depends on one package: `binfmt` (pure Blood, from the Blood package registry),
which provides the ELF64 and Mach-O 64 readers.

## What works

| Capability | Module | Status |
| --- | --- | :-: |
| Artifact identification — ELF, PE, Mach-O, ZIP, SQLite, PNG, PDF, wasm, … | `artifacts/identify.blood` | ✅ |
| ELF64 headers, sections, entry point, interpreter, `DT_NEEDED` imports | `analysis/native.blood` | ✅ |
| Mach-O 64 headers, sections, linked dylibs | `analysis/native.blood` | ✅ |
| PE32 / PE32+ header and section table | `analysis/native.blood` | ✅ |
| Debug sections, relocation sections, printable-string extraction | `analysis/native.blood`, `analysis/strings.blood` | ✅ |
| ELF symbol tables — function/object symbols, exports, undefined (imported) symbols | `analysis/native.blood` | ✅ |
| Mach-O exported symbols | `analysis/native.blood` | ✅ |
| ZIP central-directory reader and entry decompression | `artifacts/zip.blood` | ✅ |
| Android package (APK) inventory — DEX, native libs, ABIs, signature files, resource and asset counts | `analysis/android.blood` | ✅ |
| Binary `AndroidManifest.xml` — package, version, SDK levels, permissions, components | `analysis/axml.blood` | ✅ |
| DEX header — format version, size, string and class counts | `analysis/android.blood` | ✅ |
| SQLite header, tables, columns, indexes, views, triggers, overflow-page payloads | `analysis/sqlite.blood` | ✅ |
| HAR capture — requests, host grouping, status distribution | `analysis/har.blood` | ✅ |
| HTML — title, scripts, stylesheets, URLs, routes, source maps | `analysis/html.blood` | ✅ |
| Source scan — language, lines, imports, import targets, declarations, function and type names | `analysis/source.blood` | ✅ |
| Project inventory — files, languages, manifests, configuration | `analysis/project.blood` | ✅ |
| Evidence model — observed / derived / hypothesis / unsupported, source artifact, method | `evidence/model.blood` | ✅ |
| Markdown and JSON reports | `reports/markdown.blood` | ✅ |
| Provider registry with availability | `providers/registry.blood` | ✅ |
| MCP server — `initialize`, `ping`, `tools/list`, `tools/call` | `mcp/server.blood` | ✅ |
| CLI — `inspect`, `analyze`, `report`, `project`, `providers`, `doctor`, `init`, `mcp`, `--json`, `-o FILE` | `cli/main.blood` | ✅ |
| Run comparison (`compare_runs`) | — | ⛔ |
| Disassembly, call graph, function bodies, DEX code | — | ⛔ |

The ⛔ rows are registered tools that answer one `Unsupported` finding saying why. Nothing
pretends to work.

## Architecture

```
bytes ──► artifacts.identify ──► Identification { format, kind, description, evidence }
   ├──► analysis.summarize      ──► NativeSummary   (ELF64 / Mach-O 64 / PE, via binfmt)
   ├──► artifacts.entries       ──► Vec<ZipEntry>   ──► analysis.apk_inventory
   └──► analysis.summarize_source ──► SourceSummary (language, lines, imports, declarations)

findings: Vec<evidence.Finding> ──► reports.markdown     (table, certainty per row)
                                └─► reports.result_json  ({"tool","path","ok","findings":[...]})
```

Every analysis is a pure function over bytes: `[u8]` in, findings out. The CLI reads the
file and passes the bytes in; the MCP server takes a `load` callback. That is why the whole
engine is tested without a file system.

```blood
let findings: Vec<fastrea.evidence.Finding> =
    fastrea.analysis.run("inspect_artifact", "bin/demo", bytes.view_of())
```

| Directory | Namespace | Role |
| --- | --- | --- |
| `core/` | `fastrea.core` | bounds-checked reads, hex, JSON writing |
| `evidence/` | `fastrea.evidence` | `Finding`, `Certainty`, source and method |
| `artifacts/` | `fastrea.artifacts` | identification, ZIP central directory and entries |
| `analysis/` | `fastrea.analysis` | native, android, axml, sqlite, har, html, source, strings, project, tool dispatcher |
| `reports/` | `fastrea.reports` | Markdown and JSON rendering |
| `providers/` | `fastrea.providers` | provider declarations |
| `mcp/` | `fastrea.mcp` | MCP protocol handling (pure) |
| `cli/` | `fastrea.cli` | the `fast-rea` command |

## Documentation

| Document | Covers |
| --- | --- |
| [ARCHITECTURE.md](ARCHITECTURE.md) | module map, data flow, contracts |
| [BLOOD_IMPLEMENTATION.md](BLOOD_IMPLEMENTATION.md) | how the code is written in Blood |
| [MCP.md](MCP.md) | protocol surface, tools, errors |
| [CLI.md](CLI.md) | commands, exit codes, output |
| [PROVIDERS.md](PROVIDERS.md) | provider registry and availability |
| [SECURITY.md](SECURITY.md) | security model and limits |
| [TESTING.md](TESTING.md) | test suite, fixtures, what is not tested |
| [ROADMAP.md](ROADMAP.md) | what is next |
| [CONTRIBUTING.md](CONTRIBUTING.md) | how to contribute |

## Differences from REA

REA is a TypeScript/Node program that integrates external tools (Hopper, Ghidra, IDA,
frida, adb, …) behind an MCP server. Fast-rea is an independent Blood implementation of the
same idea with a much smaller scope.

| | REA | Fast-rea |
| --- | --- | --- |
| Language | TypeScript / Node.js | Blood (the whole engine) |
| Install | `npx rea-agents setup` | build the Blood package |
| External tools | many adapters | none — built-in readers only |
| Analysis depth | deep, with disassembly and dynamic capture | headers, tables, containers, text |
| Results | findings with limits | every finding classified observed / derived / hypothesis / unsupported |
| Interface | MCP server, CLI, agent setup | MCP server, CLI |

Fast-rea shares no source code with REA. REA is MIT licensed (Copyright (c) 2026 morluto)
and is credited as the reference design — see [NOTICE.md](NOTICE.md).

## Security

Read-only analysis: the engine never writes to, renames, deletes or executes the artifact,
opens no socket and uploads nothing. Every read of untrusted bytes is bounds-checked. The
only write in the program is `init`, which creates `.fast-rea/project.json`. Details in
[SECURITY.md](SECURITY.md).

## Testing

```sh
blood check .                # type and ownership check of the whole package
blood test --engine vm .     # 76 tests, no native build needed
blood test .                 # the same 76 tests on the native engine (needs Clang)
```

Fixtures are synthetic and built in code — a 64-byte ELF64 header, a stored ZIP archive,
short source strings. No real binary is checked in.

The binary was built and run on Debian 12 x86-64 with the Blood 0.0.30 toolchain and
Clang 18.1.8: `blood build . -o fast-rea` → a 375 KB binary, `blood test .` → 76 passed,
and the CLI, `providers`, `doctor`, `inspect` and `mcp` verbs were run by hand.

## License

MIT — see [LICENSE](LICENSE).
