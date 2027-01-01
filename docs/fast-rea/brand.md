# Fast-rea brand rules

Fast-rea is a fork of [anomalyco/blood](https://github.com/anomalyco/blood) at tag
`v0.0.30` (commit `c28f090`). It renames the project, not the language.

## What is Fast-rea

| Surface | Name |
| --- | --- |
| Project, repository (`sufiyan-sabeel/Fast-rea`) | Fast-rea |
| Command line | `fast-rea` (`tools/fast-rea/fast-rea`) |
| Project docs | `docs/fast-rea/` |
| Release line, release notes, roadmap | Fast-rea |

## What stays Blood

These are the language and toolchain contract. Renaming them would break source
compatibility, packages and generated artifacts, so they are not renamed:

| Surface | Stays |
| --- | --- |
| Language name | Blood |
| Source extension | `.blood` |
| Manifests | `package.blood`, `workspace.blood` |
| Toolchain binary | `blood` (also `blood-dev`) |
| Compiler command name constant | `DRIVE_CLI_NAME` = `"blood"` in `compiler/drive/cli_parse.blood` |
| Environment variables | `BLOOD_*` (`BLOOD_CC`, `BLOOD_DB`, `BLOOD_JOBS`, `BLOOD_STD_STORE`, ...) |
| Namespaces and modules | `std.*`, `pkg.*`, `blood.drive.main` and the rest of the module paths |
| On-disk caches and stores | `~/.cache/blood`, the store layout in `compiler/store_v2/` |
| Editor integrations | "Blood language support" (they highlight `.blood`, which is still Blood) |
| Diagnostics and diagnostic codes | unchanged |

## The command line

`tools/fast-rea/fast-rea` is the `fast-rea` command. It is a wrapper over the real
compiler, so everything it offers is real and tested:

- `fast-rea --version` prints `Fast-rea <version> (Blood compiler <version>; <detail>)`.
- `fast-rea --help` prints the compiler's help with `usage: fast-rea`.
- Every other verb is passed to `blood` with the same arguments and exit status.

The compiler is found through `$FAST_REA_BLOOD`, then `blood` on `PATH`.

`fast-rea fmt` does not exist. The Blood toolchain formats through `blood lint --fix`
and `blood rewrite`; a wrapper must not invent a verb the compiler does not have.

## Naming rules for new work

- Write **Fast-rea** in prose, `fast-rea` in commands and file names, and **Fast-rea**
  at the start of a sentence. Never `Fastrea`, `Fast-Rea` or `FastRea`.
- Use **Blood** for the language, the `.blood` extension, the `blood` binary and the
  `BLOOD_*` variables, even in a sentence that is about Fast-rea.
- Do not rename an internal identifier to carry the brand. A brand change that
  reaches the compiler goes through one change that updates the constant, the
  taught forms in `docs/` and `skills/`, and the drift tests together.

## What a rename inside the compiler still needs

1. `DRIVE_CLI_NAME` in `compiler/drive/cli_parse.blood`: `"blood"` -> `"fast-rea"`.
2. The root `package.blood` `name:` (the binary name) and the release packaging in
   `tools/install/` and `.github/workflows/`.
3. The taught `blood <verb>` forms in `docs/`, `skills/blood/SKILL.md` and the tests
   that compare them (`compiler/drive/skill_drift_tests.blood`,
   `compiler/drive/cli_parse_tests.blood`), in the same change.
4. A build of the compiler from that change, with `blood check`, `blood lint` and the
   reaching tests passing on it.

Until that change is built and tested, the wrapper is the honest `fast-rea` command.
