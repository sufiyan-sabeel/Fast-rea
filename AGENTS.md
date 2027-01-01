This is the Fast-rea package, written in Blood (`package.blood`, entry `fastrea.cli.main`).

Run `blood check .` and `blood test --engine vm .` after edits. See README.md, ARCHITECTURE.md
and BLOOD_IMPLEMENTATION.md. The analysis engine is pure: `[u8]` in, findings out; only
`cli/` touches the file system.
