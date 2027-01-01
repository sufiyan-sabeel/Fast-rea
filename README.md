# Fast-rea

**Reverse-engineering analysis, written in Blood.**

Fast-rea is an independent reimplementation of the [REA](https://github.com/morluto/rea)
reverse-engineering agent in the [Blood](https://github.com/anomalyco/blood) programming
language. It reads the artifacts you point it at — native executables, Android packages,
source files — and answers with findings that say how far each one can be trusted.

It is a real program with a small surface: a CLI, a Model Context Protocol (MCP) server
and a pure analysis engine that both call.

```text
$ fast-rea inspect ./bin/demo
# ./bin/demo

Findings: 7 total, 6 observed, 0 derived, 0 hypothesis, 1 unsupported.

| Certainty | Finding | Evidence |
| --- | --- | --- |
| observed | format is ELF | signature 7f454c46 at offset 0 of ./bin/demo (64 bytes) |
| observed | architecture is x86-64 (64-bit) | machine field of the ELF header |
| observed | entry point is 0x0000000000401000 | entry field of the ELF header |
...
| unsupported | call graph and function bodies | no disassembler provider is configured |
```

## What works in this build

| Capability | State | Module |
| --- | --- | --- |
| Artifact identification (ELF, PE, Mach-O, ZIP, SQLite, PNG, PDF, wasm, ...) | working | `artifacts/identify.blood` |
| ELF64 headers, sections, entry, interpreter, `DT_NEEDED` imports | working | `analysis/native.blood` |
| Mach-O 64 headers, sections, linked dylibs | working | `analysis/native.blood` |
| PE32/PE32+ header and section table | working | `analysis/native.blood` |
| ZIP central-directory reader | working | `artifacts/zip.blood` |
| Android package (APK) inventory | working | `analysis/android.blood` |
| Source file scan: language, lines, imports, declarations | working | `analysis/source.blood` |
| Evidence model: observed / derived / hypothesis / unsupported | working | `evidence/model.blood` |
| Markdown and JSON reports | working | `reports/markdown.blood` |
| Provider registry | working | `providers/registry.blood` |
| MCP server (`initialize`, `ping`, `tools/list`, `tools/call`) | working | `mcp/server.blood` |
| CLI (`inspect`, `analyze`, `report`, `providers`, `doctor`, `init`, `mcp`) | working | `cli/main.blood` |
| Website analysis, SQLite schema, HAR parsing, run comparison, project walk | **not implemented** — reported as `unsupported` | — |
| Disassembly, call graph, function bodies | **not implemented** — reported as `unsupported` | — |

Nothing on the "not implemented" lines pretends to work: the tool is registered, and calling
it answers one `Unsupported` finding that says why.

## Install and build

Fast-rea is a Blood package. It needs the Blood 0.0.30 toolchain and, to produce a native
binary, Clang 16+ (Clang 18+ on AArch64).

```sh
# toolchain
curl -fsSL https://blood-lang.org/install.sh | sh
export PATH="$HOME/.blood/bin:$PATH"

# check and test (no native build needed)
blood check .
blood test --engine vm .

# build the binary (needs Clang)
blood build . -o fast-rea
```

The project depends on one package, `binfmt` (pure Blood, from the Blood package registry),
which provides the ELF64 and Mach-O 64 readers.

## Quick start

```sh
fast-rea --help
fast-rea inspect ./some-binary
fast-rea report ./some.apk > report.md
fast-rea providers
fast-rea doctor
fast-rea mcp          # MCP server on stdin/stdout
```

## How it is built

Every analysis is a pure function over bytes: `[u8]` in, findings out. The CLI reads the
file and passes the bytes in; the MCP server takes a `load` callback. That is why the whole
engine is tested without a file system.

```blood
let findings: Vec<fastrea.evidence.Finding> =
    fastrea.analysis.run("inspect_artifact", "bin/demo", bytes.view_of())
```

Read [ARCHITECTURE.md](ARCHITECTURE.md) for the module map, [BLOOD_IMPLEMENTATION.md](BLOOD_IMPLEMENTATION.md)
for how the code is written in Blood, [MCP.md](MCP.md) for the protocol surface,
[CLI.md](CLI.md) for the commands, [PROVIDERS.md](PROVIDERS.md) for the provider registry,
[SECURITY.md](SECURITY.md) for the security model, [TESTING.md](TESTING.md) for the tests,
[ROADMAP.md](ROADMAP.md) for what is next and [CONTRIBUTING.md](CONTRIBUTING.md) for the rules.

## Differences from REA

REA is a TypeScript/Node program that integrates external tools (Hopper, Ghidra, IDA,
frida, adb, and many more) behind an MCP server. Fast-rea is an independent Blood
implementation of the same idea with a much smaller scope:

| | REA | Fast-rea |
| --- | --- | --- |
| Language | TypeScript / Node.js | Blood (the whole engine) |
| Install | `npx rea-agents setup` | build the Blood package |
| External tools | many adapters | none; built-in readers only |
| Analysis depth | deep, with disassembly and dynamic capture | headers, tables, containers, text |
| Results | findings with limits | every finding classified observed / derived / hypothesis / unsupported |
| Interface | MCP server, CLI, agent setup | MCP server, CLI |

Fast-rea shares no source code with REA. REA is MIT licensed (Copyright (c) 2026 morluto);
it is credited here as the reference design. See [NOTICE.md](NOTICE.md).

## License

MIT — see [LICENSE](LICENSE).
