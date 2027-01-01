# tools/fast-rea

The `fast-rea` command line for the Fast-rea project.

`fast-rea` is a thin wrapper over the real `blood` compiler:

- `fast-rea --version` / `-V` prints `Fast-rea <version> (Blood compiler <version>; <compiler detail>)`.
- `fast-rea --help`, `fast-rea -h` and a bare `fast-rea` print the compiler's own help
  with the usage line reading `usage: fast-rea`.
- Every other verb, flag, argument and exit status is passed to `blood` unchanged.

## Files

| File | Purpose |
| --- | --- |
| `fast-rea` | The command (POSIX `sh`, no dependencies beyond `awk` and `sed`) |
| `test_fast_rea.sh` | Tests: stub compiler by default, the real compiler when one is installed |

## Install

```sh
install -m 0755 tools/fast-rea/fast-rea ~/.local/bin/fast-rea
```

The command looks for the compiler in `$FAST_REA_BLOOD` first, then `blood` on `PATH`.
If neither exists it exits 2 and says so.

## Test

```sh
sh tools/fast-rea/test_fast_rea.sh                          # stub compiler
FAST_REA_BLOOD=/path/to/blood sh tools/fast-rea/test_fast_rea.sh   # real compiler
```

CI runs the stub form in [`.github/workflows/fast-rea-brand.yml`](../../.github/workflows/fast-rea-brand.yml).

## Why a wrapper and not a rename

The compiler's own command name is `DRIVE_CLI_NAME` in
`compiler/drive/cli_parse.blood`, and the binary name comes from the root
`package.blood`. Changing those two strings is small, but it reaches about 1,900
`blood <verb>` mentions in docs, skills, tests and CI, and those have drift tests
that compare taught forms against the CLI's own help. That rename belongs in one
change that is built and tested with the compiler; until then the wrapper gives the
`fast-rea` command without claiming a rename that was never built. See
[`docs/fast-rea/brand.md`](../../docs/fast-rea/brand.md).
