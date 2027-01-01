# Roadmap

Ordered by what unblocks the most.

1. **Build the binary in CI.** `blood build .` on a runner with Clang, and an end-to-end
   test that runs `fast-rea inspect` on a fixture.
2. **SQLite schema reader.** Read page 1, walk `sqlite_master` and report tables, columns,
   indexes, views and triggers. This is the `inspect_database` tool.
3. **HAR capture summary.** Parse a HAR with `std.json` and group requests by endpoint.
   This is the `analyze_network_capture` tool.
4. **Project inventory.** Walk a directory (with a depth and file-count limit) and report
   the file inventory, then the source analysis of each file. This is `inspect_project`.
5. **Function and call-graph analysis.** Needs a disassembler adapter behind
   `external.disassembler`; until then these stay `Unsupported`.
6. **Binary diff / run comparison.** `compare_runs` over two reports.
7. **Website analysis.** Fetch and parse a page; needs a network provider.
8. **Streaming MCP transport.** The `mcp` verb reads one batch of lines today; make it a
   proper read-loop with Content-Length framing if a client asks for it.
