# CLI reference

```
fast-rea <command> [path]
```

| Command | What it does | Exit |
| --- | --- | --- |
| `fast-rea --help` / `-h` / `help` | print the usage text | 0 |
| `fast-rea --version` / `-V` | print the version and the MCP protocol revision | 0 |
| `fast-rea inspect <path>` | identify the artifact and print the findings as Markdown | 0 |
| `fast-rea analyze <path>` | the same engine as `inspect` | 0 |
| `fast-rea report <path>` | the findings as a Markdown report (same table) | 0 |
| `fast-rea providers` | the provider registry as JSON | 0 |
| `fast-rea doctor` | build, protocol revision, provider availability | 0 |
| `fast-rea init` | write `.fast-rea/project.json` in the current directory | 0 |
| `fast-rea mcp` | MCP server on stdin/stdout | 0 |
| unknown command | message and usage on stdout | 2 |
| a verb without a path, or a missing file | message on stdout | 2 |
| no arguments | usage on stdout | 1 |

Output is Markdown for `inspect`, `analyze` and `report`; JSON for `providers`. Every
finding row carries its certainty.

The CLI never writes to the analyzed artifact and never executes it. The only write is
`init`, which creates `.fast-rea/project.json`.
