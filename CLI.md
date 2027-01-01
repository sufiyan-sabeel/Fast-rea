# CLI reference

```
fast-rea <command> [path] [options]
```

| Command | What it does | Exit |
| --- | --- | --- |
| `fast-rea --help` / `-h` / `help` | print the usage text | 0 |
| `fast-rea --version` / `-V` | print the version and the MCP protocol revision | 0 |
| `fast-rea inspect <path>` | analyse one artifact; picks the analysis from the bytes (ELF/Mach-O/PE, SQLite, HAR, HTML, source) | 0 |
| `fast-rea analyze <path>` | the same engine as `inspect` | 0 |
| `fast-rea report <path>` | the findings as a Markdown report | 0 |
| `fast-rea project <dir>` | walk a directory and inventory files, languages, manifests and configuration | 0 |
| `fast-rea providers` | the provider registry as JSON | 0 |
| `fast-rea doctor` | build, protocol revision, provider availability | 0 |
| `fast-rea init` | write `.fast-rea/project.json` in the current directory | 0 |
| `fast-rea mcp` | MCP server on stdin/stdout | 0 |
| unknown command | message and usage on stdout | 2 |
| a verb without a path, or a missing file | message on stdout | 2 |
| no arguments | usage on stdout | 1 |

## Options

| Option | Effect |
| --- | --- |
| `--json` | print the JSON result (`{"tool","path","ok","findings":[...]}`) instead of Markdown |
| `-o FILE`, `--output FILE`, `--output=FILE` | write the result to `FILE` instead of stdout |

Options may come before or after the verb.

## Output

Markdown for `inspect`, `analyze`, `report` and `project`; JSON for `providers`, and for any
verb with `--json`. Every finding row carries its certainty, its evidence and the method that
produced it.

The CLI never writes to the analyzed artifact and never executes it. The writes are `init`
(`.fast-rea/project.json`) and `-o FILE` (the answer the user asked for).

## Examples

```sh
fast-rea inspect ./bin/true
fast-rea --json inspect ./data.db
fast-rea report ./capture.har -o report.md
fast-rea project ./src
```
