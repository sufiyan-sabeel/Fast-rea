# Providers

A provider declares what it can read and whether it can run. The registry is
`fastrea.providers.builtin()`; `fast-rea providers` prints it as JSON.

| Field | Meaning |
| --- | --- |
| `name`, `version` | identity |
| `kinds` | artifact kinds it reads (`executable`, `zip`, `text`, `database`, `directory`) |
| `capabilities` | what it can answer |
| `platform` | platform requirement, or `any` |
| `available` | whether it can run in this build |
| `reason` | why it is available or not |

## Built in

| Provider | Kinds | Capabilities | Available |
| --- | --- | --- | --- |
| `fastrea.native` | `executable` | identify, headers, sections, imports, entry-point, strings, debug-sections, relocations | yes |
| `fastrea.source` | `text` | language, line-count, imports, declarations, functions, types | yes |
| `fastrea.android` | `zip` | apk-inventory, dex-list, native-libs, signature-files, binary-manifest, dex-header | yes |
| `fastrea.database` | `database` | sqlite-header, sqlite-schema, columns, indexes, views, triggers | yes |
| `fastrea.network` | `text` | har-entries, host-grouping, status-distribution | yes |
| `fastrea.web` | `text` | html-structure, assets, urls, routes, source-maps | yes |
| `fastrea.project` | `directory` | file-inventory, languages, manifests, configs | yes |
| `external.disassembler` | `executable` | disassembly, call-graph, functions | no — `FAST_REA_DISASSEMBLER` is not set |

The external provider is a declaration only: no adapter is shipped, so its capabilities are
never claimed in a result. Enabling one means implementing an adapter behind the same
interface and flipping `available` — nothing else in the engine changes.
