# Blood implementation notes

Fast-rea is written in Blood 0.0.30 (the toolchain the code was checked and tested with).
This page records what the language actually gives us, what it does not, and the rules the
code follows.

## Verified capabilities (used here)

- Packages and namespaces: one `package.blood`, one namespace per directory
  (`namespace fastrea.analysis` in `analysis/*.blood`).
- Bounds-checked reads: `std.bytes.load_u16_le` / `load_u32_le` / `load_u64_le` and
  `std.bytes.Bytes` for building byte buffers.
- Ownership: `let` locals, `mut` parameters and call-site `mut`, `move`, `.clone()`.
- Errors: `fails { .. }`, `?`, `??`, `try { .. } catch { .. }`, `let .. else { .. }`.
- `Option`, `Vec`, `str` building with `push`, string interpolation `"${x}"`.
- `std.text.lines`, `split`, `trim`, `starts_with`, `ends_with`, `contains`, `find`.
- `std.json.Cursor` for reading request fields (`opt_str`, `get_field`, `raw`).
- `std.sys.Fs` / `std.sys.Stdio` / `std.os.args` for the CLI.
- `test "..." { ... }` blocks, run by `blood test --engine vm`.

## Rules the code follows

- Every read of untrusted bytes goes through a bounds check that answers `Option`; nothing
  indexes a slice with an offset from the input.
- No `unsafe`, no FFI, no `.copy()`.
- `@overflow(wrap)` only on `core.fnv1a64`, where wrapping is the algorithm.
- Pure modules take `[u8]` and return values; only `cli/` has `needs { std.sys.* }`.
- A function that cannot answer says so in the return value; it does not fail on user input.

## What Blood did not have, and how it is handled

| Need | Handling |
| --- | --- |
| ELF64 / Mach-O 64 parsing | `binfmt` package from the Blood package registry (pure Blood) |
| A JSON parser for MCP requests | `std.json.Cursor` (fields only, no host effects) |
| JSON *writing* | `core/json.blood`: `quote`, `object`, `array` (std.json encode needs a native host) |
| A disassembler | not available; the tool answers `Unsupported` |

## Commands that were run

```sh
blood check .
blood test --engine vm .        # 42 tests
blood check <file>              # during development, per module
blood test --engine vm <file>   # during development, per module
```
