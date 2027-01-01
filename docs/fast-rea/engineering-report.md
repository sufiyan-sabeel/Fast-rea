# Fast-rea engineering report

Date: 2027-01-01
Upstream: https://github.com/anomalyco/blood at tag `v0.0.30` (commit `c28f09053cb2fdabfd3bd6ee6aa8222ad3614309`)
Destination: https://github.com/sufiyan-sabeel/Fast-rea
Transformation commit: `af3db3064658d93b7a643e8882cc7459f80982ac` — "feat: transform Blood into Fast-rea".
Follow-up commits on `main`: `51bfe58` (this report) and `3589d07` (executable bits on
`tools/fast-rea/fast-rea` and its test).

## 1. Changes implemented

| Change | Files |
| --- | --- |
| The `fast-rea` command line: brands `--version`, `--help` and a bare invocation, passes every other verb, flag and exit status to `blood` | `tools/fast-rea/fast-rea` |
| Tests for it: stub compiler by default, real compiler when installed | `tools/fast-rea/test_fast_rea.sh` |
| CI workflow running those tests and the brand/doc checks (minimal `permissions: contents: read`, `persist-credentials: false`) | `.github/workflows/fast-rea-brand.yml` |
| New project README: introduction, vision, installation, quick start, syntax examples, compiler architecture, CLI reference, package management, supported targets, benchmarks with methodology, batteries, crypto/TLS, repository map, contributing, roadmap, license and attribution | `README.md` |
| Attribution notice for the upstream project and license | `NOTICE.md` |
| Fast-rea project docs and brand rules (what is Fast-rea, what stays Blood) | `docs/fast-rea/README.md`, `docs/fast-rea/brand.md` |
| Fork note in the docs navigation | `docs/README.md` |
| Fork note on the two translated upstream READMEs | `README.zh.md`, `README.zht.md` |

Upstream files kept unchanged: `LICENSE` (MIT, Copyright (c) 2026 Anomaly),
`THIRD-PARTY-NOTICES.md`, `UNICODE-LICENSE.txt`, `AGENTS.md`, all of `compiler/`, `std/`,
`pkg/`, `apps/`, `bench/`, `editors/`, `site/`, `skills/`, `examples/`, `.github/workflows/*`
(other than the new workflow) and every `.blood` source file.

No file was renamed and no string inside the compiler was changed.

## 2. Compiler architecture preserved or modified

Preserved. Nothing under `compiler/`, `std/` or `pkg/` was modified. The pipeline
(front end, check/derive/eval, ownership/CFG/BIR, codegen/LLVM, store, driver) is the
upstream v0.0.30 pipeline.

The compiler's own command name is `DRIVE_CLI_NAME` in `compiler/drive/cli_parse.blood`
(currently `"blood"`) and the binary name comes from the root `package.blood` `name:`.
Renaming those two is the real Fast-rea CLI rename; it was **not** done, because a
change to the compiler has to be built and tested, and the compiler could not be built
in the environment this report was written in (section 5). It is the first roadmap item
in `README.md` and the exact steps are in `docs/fast-rea/brand.md`.

## 3. New features

- `fast-rea --version` -> `Fast-rea 0.0.30 (Blood compiler 0.0.30; #b47e811c, store vintage #0a10e4f8)`
- `fast-rea --help`, `fast-rea -h` and a bare `fast-rea` -> the compiler's own help with
  `usage: fast-rea` on the usage line.
- Compiler lookup through `$FAST_REA_BLOOD`, then `blood` on `PATH`; a clear message and
  exit 2 when neither exists.
- `fast-rea new|check|test|build|run|lint|pkg|map|show|bench|profile|toolchain|lsp|guide|rewrite`
  all reach the real compiler with the same arguments and exit status.

`fast-rea fmt` is deliberately absent: the Blood toolchain has no `fmt` verb
(`blood lint --fix` and `blood rewrite` cover formatting), and a wrapper must not invent
a verb the compiler does not have.

## 4. Test results

Environment: Debian 12 x86-64 sandbox, 2 GB RAM, no Clang, no `wasm-ld`, no Rust.
Compiler used for the checks: the published upstream release
`blood-0.0.30-linux-x86_64` (SHA-verified download from the upstream release page).

| Check | Command | Result |
| --- | --- | --- |
| `fast-rea` command, stub compiler | `sh tools/fast-rea/test_fast_rea.sh` | 14 checks, 14 passed, 0 failed |
| `fast-rea` command, real 0.0.30 compiler | `FAST_REA_BLOOD=<blood> sh tools/fast-rea/test_fast_rea.sh` | 13 checks, 13 passed, 0 failed |
| CI brand/doc checks | the shell steps of `.github/workflows/fast-rea-brand.yml` run locally | passed |
| Workflow YAML | `yaml.safe_load` | valid; job `brand`, permissions `contents: read` |
| README links | every relative link in `README.md` resolved | 90 links checked, 0 missing |
| Scaffold + check a package | `blood new hello`, then `blood check` in it | `ok: check` |
| Run the scaffolded test in the VM engine | `blood test --engine vm` in `hello` | picked=1 executed=1 passed=1 failed=0 |
| Typecheck a compiler file | `blood check compiler/drive/cli_parse.blood` | `ok: check` (1.8 s) |
| Compiler unit tests in the VM engine | `blood test --engine vm compiler/drive/cli_parse_tests.blood` | picked=86 executed=10 passed=10 failed=0 refused=76 |

The 76 refused tests need host effects (they run the compiler as a process), which the
VM test engine refuses without native execution. They are not failures, and they were
not run: no Clang is available to build the test binaries.

No upstream test suite was run in full, so this report makes no claim that the full
suite passes.

## 5. Build results

Not built. Blockers, in the order they bite:

1. **No C toolchain.** `clang` and `wasm-ld` are not installed, there is no root and no
   package manager. `blood test` on a native target stops with
   `refused ... could not start clang; ... Blood requires Clang 16+`.
2. **Not enough memory to check or build the compiler.** The sandbox has about 2 GB
   (1.6 GB limit). `blood check compiler/` and `blood check compiler/drive` both end in
   `blood trap: arena_out_of_memory` (`std/vec.blood:247`, `compiler/eval/value.blood:849`)
   after about 50 s. Single files check fine.
3. **No bootstrap chain.** `blood build --dev blood.drive.main` needs both of the above.

So the compiler was not rebuilt from this fork and no Fast-rea compiler binary exists.
The `fast-rea` command delegates to the published upstream Blood 0.0.30 compiler, which
is exactly what it says it does.

## 6. Performance measurements

None. No benchmark was run and no speed or size claim is made for this fork. The
numbers quoted in `README.md` are upstream's, with their sources named:
the wasm size result in `bench/wasm/README.md` (25% to 27% smaller after gzip) and the
upstream "about 0.2 seconds" incremental-check figure. `bench/wasm/README.md` itself
states that speed numbers are left out until they are measured again.

## 7. Git commit hash

`af3db3064658d93b7a643e8882cc7459f80982ac` on branch `main`.

The destination repository starts from a shallow snapshot of upstream `v0.0.30`
(`c28f090`, depth 1), so the upstream history is not carried over; attribution is kept
in `LICENSE`, `THIRD-PARTY-NOTICES.md` and `NOTICE.md`.

## 8. Destination GitHub URL

https://github.com/sufiyan-sabeel/Fast-rea

## 9. Remaining limitations and next steps

- **The compiler still calls itself `blood`.** `DRIVE_CLI_NAME` and the root
  `package.blood` `name:` are unchanged. The rename touches about 1,900 `blood <verb>`
  mentions across 622 files, including tests that compare taught forms with the CLI's
  help (`compiler/drive/skill_drift_tests.blood`, `compiler/drive/cli_parse_tests.blood`).
  It must be one change that is built and tested.
- **No Fast-rea release artifacts.** Release workflows
  (`compiler-release.yml`, `release-tool.yml`, `tools/install/*`) still name and package
  `blood` binaries. They were audited, not changed: their permissions are already
  minimal (`contents: read`, no `pull_request_target`, GitHub-provided tokens only) and
  no secret is hardcoded.
- **Upstream-only automation.** Several workflows are wired to the upstream project:
  `deploy-site.yml` and `sync-tree-sitter.yml` push to `anomalyco` repositories with
  their own secrets (`TREE_SITTER_MIRROR_TOKEN`, the site deploy), and the `triage-*`
  workflows act on upstream issues. In this fork they will fail or do nothing until they
  are pointed at this repository or removed; that is a maintainer decision and was left
  untouched.
- **No benchmarks re-run.** `bench/wasm` needs Clang, `wasm-ld` and Rust; the compiler
  benchmarks need a built compiler.
- **`site/` is upstream's website** (`blood-lang.org`, built with `blood-web` and
  deployed to Cloudflare Workers). It was not rebranded; the fork has no site of its own.
- **Editor integrations** still describe "Blood language support". That is correct for a
  fork whose language is still Blood; renaming them would rename the language, not the
  project.
- **The `fast-rea` command is POSIX `sh`**, while `AGENTS.md` asks for new repo tooling
  in Blood. A Blood-native `fast-rea` app would need a compiler build to ship and test,
  which is blocked by section 5; the wrapper is the tested alternative.
- **`tools/fast-rea/test_fast_rea.sh` was written for CI**, so it also adds a `.sh` file
  that the repository's own tooling conventions discourage. It is covered by the new
  workflow, which runs in seconds and needs no toolchain.
