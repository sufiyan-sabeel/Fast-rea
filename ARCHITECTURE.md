# Architecture

Fast-rea is one Blood package (`package.blood`, name `fastrea`) whose directories are
namespaces under `fastrea.`. The analysis engine is pure; the CLI and the MCP server are two
thin edges over it.

```
fast-rea/
  package.blood          package manifest: name, entry (fastrea.cli.main), deps
  core/                  fastrea.core       bounds-checked reads, hex, JSON writing
  evidence/              fastrea.evidence   Finding and Certainty
  artifacts/             fastrea.artifacts  identification, ZIP central directory and entries
  analysis/              fastrea.analysis   native, android, axml, sqlite, har, html, source,
                                             strings, project, and the tool dispatcher
  reports/               fastrea.reports    Markdown and JSON rendering
  providers/             fastrea.providers  provider declarations and availability
  mcp/                   fastrea.mcp        MCP protocol handling (pure)
  cli/                   fastrea.cli        the fast-rea command
```

## The data flow

```
bytes ──► artifacts.identify ──► Identification { format, kind, description, evidence }
   │
   ├──► analysis.summarize ──► NativeSummary (ELF64 / Mach-O 64 / PE)      [via binfmt]
   ├──► artifacts.entries   ──► Vec<ZipEntry> ──► analysis.apk_inventory
   └──► analysis.summarize_source ──► SourceSummary (language, lines, imports, declarations)

findings: Vec<evidence.Finding>  ──► reports.markdown  (table with a certainty per row)
                                 └─► reports.result_json ({"tool","path","ok","findings":[...]})
```

`analysis.run(tool, path, bytes)` is the single dispatch point. The CLI calls it with bytes
read from a file; the MCP server calls it with bytes its `load` callback returned. A tool
that is registered but not implemented answers `analysis.unsupported_tool`, which is one
`Unsupported` finding naming the reason.

## Evidence model

Every answer is a `Finding { claim, certainty, detail, source, method }`. `certainty` is one of
`Observed` (read out of the bytes), `Derived` (computed by a documented rule),
`Hypothesis` (unconfirmed) or `Unsupported` (cannot answer, with the reason). `source` names the artifact and `method` the
reader that produced the finding; the engine stamps both. Reports print the class, the
evidence and the method of every row, and a count per class at the top.

## Module contracts

| Module | Entry points | Purity |
| --- | --- | --- |
| `fastrea.core` | `u16_le` `u32_le` `u64_le` `u16_be` `u32_be` `u64_be` `span` `checked_add` `starts_with` `matches_at` `hex_u64` `cstr` `fnv1a64` `quote` `object` `array` | pure |
| `fastrea.evidence` | `Finding` `Certainty` `observed` `derived` `hypothesis` `unsupported` `certainty_label` `count` | pure |
| `fastrea.artifacts` | `identify` `entries` `find_entry` `stored_zip_fixture` | pure |
| `fastrea.analysis` | `summarize` `apk_inventory` `apk_manifest` `dex_info` `sqlite_header` `sqlite_objects` `sqlite_columns` `summarize_har` `summarize_html` `scan_strings` `summarize_source` `summarize_project` `run` `run_json` `resolve_tool` | pure |
| `fastrea.reports` | `markdown` `finding_json` `result_json` | pure |
| `fastrea.providers` | `builtin` `find` `available` `registry_json` | pure |
| `fastrea.mcp` | `handle` `tools` `tools_list_result` `initialize_result` `response` `error_response` | pure |
| `fastrea.cli` | `main` `usage_text` `version_text` `doctor_text` | reads files, writes stdout |

Only `fastrea.cli` touches the outside world: it reads the artifact the user names, writes
the answer to stdout, and reads stdin for the `mcp` verb.
