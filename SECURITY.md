# Security model

Fast-rea analyzes artifacts the user provides. The rules below are what the code does, not
aspirations.

## What Fast-rea does

- **Read-only analysis.** The engine takes `[u8]` and returns values. It never writes to,
  renames, deletes or executes the artifact. The only write in the program is `init`, which
  creates `.fast-rea/project.json`.
- **No execution of unknown files.** There is no process spawning anywhere in this code.
- **Bounds-checked parsing.** Every read of untrusted bytes goes through `Option`-returning
  helpers (`fastrea.core`, `binfmt`); a malformed header is a value, never a trap.
- **Resource limits.** `core.MAX_INPUT_BYTES` (256 MiB) is the input ceiling, `MAX_STRINGS`
  and `artifacts.MAX_ZIP_ENTRIES` (200 000) cap what an archive can make Fast-rea allocate,
  and `analysis.MAX_LINE_CHARS` caps a kept source line.
- **No network.** Nothing in the code opens a socket.
- **No upload.** Findings stay on the machine and go only to stdout.
- **Evidence, not assertion.** Every finding says whether it is observed, derived, a
  hypothesis, or unsupported. A tool that is not implemented says so.

## What Fast-rea does not do

- It does not sandbox or run samples, so it makes no claim about dynamic behavior.
- It does not verify code signatures (it lists the signature files an APK contains).
- It does not fetch websites or open databases.
- It does not protect you from a malicious artifact beyond memory safety: the parsers are
  bounds-checked, but a crafted image can still produce misleading metadata.

## Authorization boundary

Only analyze software and systems you own or are authorized to inspect. Fast-rea has no
notion of authorization and cannot check it; that decision is yours.

## Reporting a problem

Open a private security advisory on the repository rather than a public issue.
