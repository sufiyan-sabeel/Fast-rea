#!/usr/bin/env python3
"""Connect a real MCP client (the official Python SDK) to `fast-rea mcp` and test the handshake.

This is an integration test, not part of the Blood test suite: it needs the built binary and
the `mcp` Python package (`pip install mcp`).

Usage: python3 tests/mcp_client_test.py ./fast-rea
"""
import asyncio
import json
import os
import sqlite3
import sys
import tempfile

from mcp import ClientSession
from mcp.client.stdio import StdioServerParameters, stdio_client


def make_fixtures(tmp: str) -> tuple[str, str]:
    db = os.path.join(tmp, "demo.db")
    con = sqlite3.connect(db)
    con.execute("PRAGMA page_size=512")
    con.execute("CREATE TABLE users(id INTEGER PRIMARY KEY, name TEXT, email TEXT)")
    con.execute("CREATE INDEX idx_users_email ON users(email)")
    con.execute("CREATE VIEW active_users AS SELECT id, name FROM users")
    con.commit()
    con.close()
    src = os.path.join(tmp, "main.py")
    with open(src, "w") as f:
        f.write("import os\n\ndef main():\n    return 0\n\nclass Thing:\n    pass\n")
    return db, src


async def main(binary: str) -> int:
    tmp = tempfile.mkdtemp(prefix="fast-rea-mcp-")
    db, src = make_fixtures(tmp)
    params = StdioServerParameters(command=binary, args=["mcp"], env=dict(os.environ))
    checks = []

    def check(name: str, ok: bool, detail: str = "") -> None:
        checks.append((name, ok, detail))
        print(("PASS " if ok else "FAIL ") + name + (f" — {detail}" if detail else ""))

    async with stdio_client(params) as (read, write):
        async with ClientSession(read, write) as session:
            init = await session.initialize()
            info = getattr(init, "server_info", None) or getattr(init, "serverInfo", None)
            proto = getattr(init, "protocol_version", None) or getattr(init, "protocolVersion", None)
            check("initialize handshake", True, f"server={info.name} protocol={proto}")
            check("server name is fast-rea", info.name == "fast-rea", info.name)

            tools = await session.list_tools()
            names = [t.name for t in tools.tools]
            check("tools/list returns tools", len(names) >= 9, f"{len(names)} tools: {', '.join(names)}")
            def schema(t):
                return getattr(t, "input_schema", None) or getattr(t, "inputSchema", None) or {}
            check("every tool has an input schema", all(schema(t).get("type") == "object" for t in tools.tools))
            check("required argument is path", all("path" in schema(t).get("required", []) for t in tools.tools))

            res = await session.call_tool("inspect_database", {"path": db})
            text = res.content[0].text if res.content else ""
            payload = json.loads(text) if text.startswith("{") else {}
            claims = [f["claim"] for f in payload.get("findings", [])]
            check("tools/call inspect_database", any("SQLite 3 database" in c for c in claims),
                  f"{len(claims)} findings")
            check("findings carry source and method",
                  all(f.get("source") == db and f.get("method") == "sqlite-page-walk" for f in payload.get("findings", [])),
                  payload.get("findings", [{}])[0].get("method", "?"))
            check("schema findings include the table columns",
                  any("columns: id, name, email" in c for c in claims))

            res = await session.call_tool("analyze_source", {"path": src})
            payload = json.loads(res.content[0].text)
            claims = [f["claim"] for f in payload["findings"]]
            check("tools/call analyze_source", any("language is Python" in c for c in claims))
            check("source method is source-line-scan", payload["findings"][0]["method"] == "source-line-scan")

            res = await session.call_tool("compare_runs", {"path": db})
            payload = json.loads(res.content[0].text)
            check("unimplemented tool answers Unsupported",
                  payload["findings"][0]["certainty"] == "unsupported"
                  and payload["findings"][0]["claim"] == "compare_runs cannot run",
                  payload["findings"][0]["claim"])

            res = await session.call_tool("inspect_artifact", {"path": os.path.join(tmp, "missing.bin")})
            payload = json.loads(res.content[0].text)
            check("unreadable path answers a finding, not a crash",
                  payload["findings"][0]["claim"] == "artifact not read",
                  payload["findings"][0]["claim"])

            try:
                await session.call_tool("teleport", {"path": "x"})
                check("unknown tool is a protocol error", False, "no error raised")
            except Exception as exc:  # the SDK raises on a JSON-RPC error response
                check("unknown tool is a protocol error", "unknown tool" in str(exc), str(exc)[:80])

    failed = [c for c in checks if not c[1]]
    print(f"\n{len(checks)} checks, {len(checks) - len(failed)} passed, {len(failed)} failed")
    return 1 if failed else 0


if __name__ == "__main__":
    binary = sys.argv[1] if len(sys.argv) > 1 else "/scratch/work/app/fastrea/fast-rea"
    raise SystemExit(asyncio.run(main(binary)))
