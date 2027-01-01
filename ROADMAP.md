# Roadmap

Done:

- Artifact identification, ELF64 / Mach-O 64 / PE headers, sections, imports, debug sections,
  relocations, string extraction.
- ZIP central directory and entry decompression; APK inventory; binary manifest
  (`AndroidManifest.xml`) parsing; DEX header.
- SQLite header validation and schema discovery (tables, columns, indexes, views, triggers).
- HAR capture summaries; HTML structure, assets, routes and source maps.
- Source scan with function and type names; project inventory.
- Evidence with source artifact and method; JSON output; `-o FILE`; `project` verb.

Next:

1. **SQLite row data and overflow pages.** The schema walk refuses a payload that spills onto
   an overflow page; read the overflow chain and report row counts.
2. **Token-aware source parsing.** Resolve imports to files (a dependency graph), and index
   symbols across a project.
3. **Disassembler adapter.** Implement `external.disassembler` behind the provider interface;
   until then disassembly and call graphs stay `Unsupported`.
4. **Run comparison.** `compare_runs` over two stored reports.
5. **Network provider.** Fetch a URL (behind an explicit flag) and reuse the HTML scan.
6. **CI on macOS and Windows**, and an end-to-end test that runs the built binary on a
   fixture in CI.
