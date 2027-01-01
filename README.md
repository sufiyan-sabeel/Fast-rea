<div align="center">

<img src="docs/assets/blood.svg" alt="Fast-rea" width="320">

**Fast-rea — a fast, self-hosting compiler for the Blood language.**

[Guide](docs/guide/README.md) · [Examples](examples/README.md) · [Fast-rea docs](docs/fast-rea/README.md) · [Compiler](compiler/README.md)

</div>

> [!WARNING]
> **Fast-rea is early pre-alpha, like the Blood toolchain it builds on, and will change a lot with no backward compatibility before 1.0.**
> The ownership checker has [known gaps](.github/SECURITY.md#what-blood-does-and-doesnt-protect). For cryptography and TLS, see [Cryptography and TLS](#cryptography-and-tls).

## Introduction

**Fast-rea** is the project, command and repository name of this fork. The language it
compiles is **Blood**: sources are `.blood` files, manifests are `package.blood` and
`workspace.blood`, the toolchain binary is `blood`, and environment variables use the
`BLOOD_*` prefix. Fast-rea adds the `fast-rea` command line in front of that toolchain
(see [CLI reference](#cli-reference)) and does not change the language.

Blood compiles to native code and WebAssembly from a self-hosting compiler written in
Blood. The full language, standard library, packages, compiler and tooling live in this
one repository.

- **Incremental checks.** `blood check` reuses earlier results, and `blood test` skips tests whose results can't have changed. Upstream reports that, in Blood's own 3.6 million lines, checking a one-line change to a compiler function took about 0.2 seconds (upstream measurement, not re-run in this fork).
- **Easy to test.** Functions list the services they use, such as the file system or the clock, so tests can replace them.
  - **Property-based testing** runs a test with generated input and shrinks failures to small examples.
  - **Model checking** tests a condition in every reachable state of a finite model, using the [`verify`](pkg/verify/) library.
- **Memory safety.** Blood checks ownership at compile time, with no garbage collector and no lifetime parameters.
- **Structured concurrency.** Tasks can race, run in parallel or have a time limit. A scope waits for all of its tasks before it returns.
- **Compile-time code generation.** `@derive` generates JSON, command-line and HTTP code.
- **Batteries included.** The repository includes libraries for [native UI, SQL, HTTP and more](#batteries-included).
- **Small WebAssembly.** Upstream's benchmark module is 25% to 27% smaller than the Rust version after gzip compression ([`bench/wasm/README.md`](bench/wasm/README.md#size)).

## Project vision

Fast-rea keeps the Blood language and compiler exactly as they are and puts one name on
the project: a fast compiler driver that stays honest about what it is — a wrapper over
the real `blood` toolchain, with no invented verbs and no renamed language.

Three rules decide what is Fast-rea and what stays Blood:

| Thing | Name |
| --- | --- |
| Project, repository, command line, release line | **Fast-rea** |
| Language, `.blood` sources, `blood` toolchain binary, `BLOOD_*` env vars, `std.*` / `pkg.*` | **Blood** (unchanged) |

The long-term goal is a Fast-rea-branded toolchain end to end — its own command name
inside the compiler, its own release artifacts, and its own documentation — reached by
measured steps rather than a global search-and-replace. See [Roadmap](#roadmap).

## Installation

Fast-rea currently ships no release binaries of its own. Two supported ways to get the
`fast-rea` command:

**1. Upstream Blood toolchain + the Fast-rea command line (works today).**

```sh
# Install the Blood 0.0.30 toolchain from the upstream project
curl -fsSL https://blood-lang.org/install.sh | sh
export PATH="$HOME/.blood/bin:$PATH"

# Put the fast-rea command on PATH
git clone https://github.com/sufiyan-sabeel/Fast-rea && cd Fast-rea
install -m 0755 tools/fast-rea/fast-rea ~/.local/bin/fast-rea
fast-rea --version
```

The command finds the compiler through `$FAST_REA_BLOOD`, then `blood` on `PATH`.

**2. Build the compiler from source.**

```sh
git clone https://github.com/sufiyan-sabeel/Fast-rea && cd Fast-rea
blood build --dev blood.drive.main -o /tmp/blood-new   # needs a Blood 0.0.30 toolchain
```

Building the compiler needs a Blood 0.0.30 toolchain and Clang 16+ (Clang 18+ on
AArch64). See [`docs/compiler-workflow.md`](docs/compiler-workflow.md).

| Platform | Needs |
|---|---|
| macOS 15+ on Apple Silicon | Xcode Command Line Tools (Apple Clang 17+ or Clang 18+) |
| Linux x86-64 | glibc 2.27+, Clang 16+, an Intel Haswell or AMD Zen CPU or newer |
| Linux arm64 | glibc 2.27+, Clang 18+, an AWS Graviton2 or Raspberry Pi 5 CPU or newer |
| Windows 10/11 x86-64 | Experimental, see the [Windows guide](docs/windows-bootstrap.md) |

## Quick start

```sh
fast-rea new hello && cd hello
fast-rea test
fast-rea run
```

`fast-rea new hello` creates a package with `main.blood` and `package.blood`:

```blood
namespace hello

pub fn greet() -> str {
    "hello from hello\n"
}

pub fn main() needs { std.sys.Stdio } fails { std.sys.IoError } {
    std.sys.Stdio.write_out(greet())?
}

test "greets" {
    assert greet() == "hello from hello\n"
}
```

To check, test and run the compiler's own code:

```sh
blood check compiler/drive/cli_parse.blood
blood test --engine vm compiler/drive/cli_parse_tests.blood
blood lint compiler/own/
```

## Syntax examples

### Replace a service in a test

`provide` gives `page_size` an in-memory file system for this test.

```blood
fn page_size() -> u64 needs { std.sys.Fs } {
    let text = std.sys.Fs.read_text("page_size.txt") ?? ""
    std.num.parse_u64(text.trim()) ?? 25
}

test "read the page size from a file" {
    provide { std.sys.MemFs } {
        std.sys.write_text("page_size.txt", "50\n")?
        assert page_size() == 50
    }
}
```

### Find a pagination error

This property test fails because `page_count` rounds down when the last page is partly full.

```blood
fn page_count(rows: u64) -> u64 { rows / 25 }

test "all rows fit on the pages" (seed: u64, mut random: std.Tape) {
    let rows = random.pick(1000)
    assert page_count(rows) * 25 >= rows
}
```

With seed 0, `blood test` shrinks the input from 535 rows to 1 row.

### Race two requests

```blood
test "the faster replica responds first" {
    provide { std.tasks.Tasks.Deterministic } {
        let source = race {
            { std.tasks.sleep(std.time.millis(40))?; "primary" },
            { std.tasks.sleep(std.time.millis(10))?; "replica" },
        }
        assert source == "replica"
    }
}
```

### HTTP and JSON

`@derive(http.Api)` generates a router and a client from one definition.

```blood
@derive(std.Json, Eq, Show)
struct User { id: i64, name: str }

@derive(http.Api)
service Users {
    @http.get(path: "/users/{id}")
    fn get(id: i64) -> User
}

layer Users.Live: Users {
    fn get(id: i64) -> User { User { id, name: "Ada" } }
}

test "get a user" {
    provide { Users.Live, Users.Http.App, http.Call.Loopback } {
        assert Users.Http.Client { base: "http://local" }.get(42)?.name == "Ada"
    }
}
```

More examples live in [`examples/`](examples/README.md) and [`docs/guide/`](docs/guide/README.md).

## Compiler architecture

The compiler is written in Blood and bootstraps from a previous release. Pipeline map
(from [`compiler/README.md`](compiler/README.md)):

| Stage | Directories |
| --- | --- |
| Front end (lex, parse, AST, ingest, resolve) | `syntax/`, `ingest/`, `resolve/`, `rewrite/` |
| Types, derives & compile-time eval | `check/`, `derive/`, `eval/`, `comptime/` |
| Ownership, CFG & BIR verification | `cfg/`, `own/`, `prove/`, `bir/`, `ir/` |
| Code generation, linking & backends | `codegen/`, `emit/`, `llvm/`, `asm/`, `link/`, `dev/`, `dev_arm64/`, `dev_x64/` |
| Store, query engine & serialization | `store_v2/`, `query/`, `codec/` |
| Driver, diagnostics, lint & tooling | `drive/`, `drive_core/`, `diag/`, `print/`, `lint/`, `find/`, `lsp/`, `runner/` |

Native code goes through LLVM; WebAssembly goes through the same emitter with `wasm-ld`.
Compiler caching uses the store (`compiler/store_v2/`) with the stage caches described in
[`docs/invariants.md`](docs/invariants.md). Fast-rea changes none of this.

## CLI reference

`fast-rea` runs the real `blood` compiler. It brands `--version`, `--help` and a bare
invocation, and passes every other verb, flag and exit status through unchanged.

| Command | What it does |
| --- | --- |
| `fast-rea --version` | Print `Fast-rea <version> (Blood compiler <version>; ...)` |
| `fast-rea --help` | Usage, verbs and flags |
| `fast-rea new` | Create a package, library or workspace (`--lib`, `--workspace`) |
| `fast-rea check` | Typecheck and check ownership |
| `fast-rea test` | Run tests (`-k`, `--list`, `--release`, `--seed`, `--fuzz`, `--replay`, `--engine vm`) |
| `fast-rea build` | Compile a binary, shared library, wasm or IR (`-o`, `--dev`, `--opt`, `--lto`, `--target`) |
| `fast-rea run` | Build and run an entry or a `.blood` script |
| `fast-rea lint` | Soundness, style and dead-code lints (`--fix`) |
| `fast-rea pkg` | Manage dependencies (`add`, `remove`, `update`, `lock`, `fetch`, `why`, `info`, `search`, `show`, `graph`) |
| `fast-rea map`, `fast-rea show` | Workspace tree, module deps, outline, symbol inspection |
| `fast-rea bench`, `fast-rea profile` | Benchmark harness and performance diagnosis |
| `fast-rea toolchain` | Install and select compiler versions |
| `fast-rea lsp` | Language server |
| `fast-rea guide`, `fast-rea rewrite` | Language/CLI guide and source rewrites |

There is no `fast-rea fmt` verb: the Blood toolchain formats through
`blood lint --fix` and `blood rewrite`, and Fast-rea does not invent a command for it.
`blood --help-all` lists every verb.

## Package management

Packages are declared in `package.blood` and resolved by `blood pkg`; a workspace lists
members in `workspace.blood`.

```sh
fast-rea pkg add http          # add a dependency
fast-rea pkg search json       # search the offline registry
fast-rea pkg info              # read package.lock and the workspace
fast-rea pkg update            # update the lock file
```

See [`docs/guide/packages.md`](docs/guide/packages.md).

## Supported targets

Pass a short name or an LLVM triple to `--target` on `build`, `run` or `profile`. The
full table, including Apple app targets and cross-compile notes, is in
[`docs/targets.md`](docs/targets.md).

| Short name | Triple | Status |
| --- | --- | --- |
| `macos-arm64` | `aarch64-apple-darwin` | Tested in CI, release binary |
| `linux-x64` | `x86_64-unknown-linux-gnu` | Tested in CI, release binary |
| `linux-arm64` | `aarch64-unknown-linux-gnu` | Release CI, QEMU-smoked |
| `windows-x64` | `x86_64-pc-windows-msvc` | Experimental, tested in CI |
| `wasm32-unknown` | `wasm32-unknown-unknown` | Tested in CI, needs `wasm-ld` |
| `wasm32-wasi` | `wasm32-wasip1` | Cross-compile, needs `wasm-ld` |
| `android-arm64` | `aarch64-unknown-linux-android28` | Cross-compile (NDK API 28+) |
| `ios-arm64`, `tvos-arm64`, `visionos-arm64`, `watchos-arm64` | Apple app targets | `staticlib` and `ir` only, macOS host |

## Benchmarks

Fast-rea adds no benchmark numbers of its own: nothing in this fork has been measured yet.
The benchmarks that ship with the repository are reproducible and live in [`bench/`](bench/README.md):

- **WebAssembly size and speed** — [`bench/wasm/README.md`](bench/wasm/README.md): six
  workloads compiled for `wasm32-unknown-unknown` in both Blood and Rust, run in Bun (JSC)
  and Node (V8). Methodology: identical ABI, pinned fixture checksums, ABBA interleaving
  over 21 samples of at least 25 ms after 5 warmups, both modules must pass every gate
  before a table prints. The recorded size result is that Blood's module is 25% to 27%
  smaller after gzip; the README states that speed numbers are left out until they are
  measured again.
- **Compiler performance** — `blood profile` and `blood bench` (`--compare`, `--save`),
  see [`docs/guide/perf.md`](docs/guide/perf.md).
- Other suites — `bench/1brc`, `bench/jsonbench`, `bench/compress`, `bench/concurrency-arena`,
  `bench/ui`, `bench/tui-stack` and more, listed in [`bench/README.md`](bench/README.md).

A claim of a speedup in this fork must come with a command, a machine and a saved report.

## Batteries included

| Area | Packages |
|---|---|
| Apps and terminals | [`ui`](pkg/ui/), [`tui`](pkg/tui/), [`terminal`](pkg/terminal/), [`vt`](pkg/vt/), [`motion`](pkg/motion/) |
| Databases | [`sql`](pkg/sql/), [`bsqlite`](pkg/bsqlite/), [`pg`](pkg/pg/), [`redis`](pkg/redis/), [`kv`](pkg/kv/) |
| Networking and monitoring | [`http`](pkg/http/), [`grpc`](pkg/grpc/), [`jsonrpc`](pkg/jsonrpc/), [`otel`](pkg/otel/), [`metrics`](pkg/metrics/) |
| Cryptography and TLS | [`crypto`](pkg/crypto/), [`crypto.awslc`](pkg/crypto/awslc/), [`tls`](pkg/tls/), [`tls.awslc`](pkg/tls/awslc/), [`jwt`](pkg/jwt/) |
| Data formats | [`toml`](pkg/toml/), [`yaml`](pkg/yaml/), [`csv`](pkg/csv/), [`cbor`](pkg/cbor/), [`msgpack`](pkg/msgpack/), [`proto`](pkg/proto/), [`md`](pkg/md/) |
| Compression and archives | [`std.compress`](std/compress/), [`lz4`](pkg/lz4/), [`xz`](pkg/xz/), [`snappy`](pkg/snappy/), [`zip`](pkg/zip/), [`tar`](pkg/tar/) |
| Text | [`regex`](pkg/regex/), [`diff`](pkg/diff/), [`fuzzy`](pkg/fuzzy/), [`syntax`](pkg/syntax/) |
| Images, audio and math | [`image`](pkg/image/), [`audio`](pkg/audio/), [`color`](pkg/color/), [`math`](pkg/math/) |

## Cryptography and TLS

Blood doesn't pick a crypto or TLS library for you. Packages like `http`, `grpc`, `pg`,
`redis` and `jwt` ask for `crypto.Crypto` or `tls.Tls`, and you provide one in `main`:

- **AWS-LC (use this for real apps):** [`crypto.awslc`](pkg/crypto/awslc/) and
  [`tls.awslc`](pkg/tls/awslc/) wrap [AWS-LC](https://github.com/aws/aws-lc), an audited
  fork of BoringSSL, plus the reference Argon2 library. Add them with `allow_ffi: true` in
  `package.blood`.
- **Native Blood (in progress, unaudited):** `crypto.Unaudited` and `tls.Unaudited` are
  pure-Blood versions. Use them for tests and experiments only, as with `std.crypto`,
  BLAKE3, `bls`, `kzg`, `merkle` and `secp256k1`.
- **No TLS:** `tls.Disabled` turns TLS off and rejects any TLS connection.

## Repository

| Directory | Contents |
|---|---|
| [`examples/`](examples/README.md) | Small programs |
| [`apps/`](apps/) | Applications including [`bgrep`](apps/bgrep/), [`bfd`](apps/bfd/) and [`bjq`](apps/bjq/) |
| [`std/`](std/) | Standard library |
| [`pkg/`](pkg/) | First-party packages |
| [`editors/`](editors/README.md) | Editor setup for VS Code, Zed, Neovim and Sublime Text |
| [`compiler/`](compiler/) | Self-hosting compiler |
| [`bench/`](bench/README.md) | Benchmarks, including [`bench/wasm/`](bench/wasm/README.md) |
| [`tools/fast-rea/`](tools/fast-rea/README.md) | The `fast-rea` command and its tests |
| [`docs/fast-rea/`](docs/fast-rea/README.md) | Fast-rea project docs, brand rules and the engineering report |
| [`skills/blood/`](skills/blood/SKILL.md) | Instructions for coding agents |

## Contributing

Read [`AGENTS.md`](AGENTS.md) first: it is the project's contract for how code, tests,
docs and commits are written. Then:

1. [`docs/style.md`](docs/style.md) — house style, naming, visibility, APIs.
2. [`docs/invariants.md`](docs/invariants.md) — architecture invariants and owners.
3. [`docs/compiler-workflow.md`](docs/compiler-workflow.md) — edit, test, lint and build.
4. [`CONTRIBUTING.md`](CONTRIBUTING.md) — the short version.

Fast-rea-specific changes (the `fast-rea` command, brand docs) are tested by
`sh tools/fast-rea/test_fast_rea.sh`, which runs in CI in
[`.github/workflows/fast-rea-brand.yml`](.github/workflows/fast-rea-brand.yml).

## Roadmap

Done in this fork:

- The `fast-rea` command line, tested against a stub compiler and the real Blood 0.0.30
  compiler, plus a CI workflow for it.
- Fast-rea project docs: brand rules, CLI reference, attribution, engineering report.

Next, in order, each gated on being able to build and test the compiler:

1. Make `fast-rea` the compiler's own command name (`DRIVE_CLI_NAME` in
   `compiler/drive/cli_parse.blood` and the root `package.blood` name), and sweep the
   taught `blood <verb>` forms in `docs/`, `skills/` and the drift tests in the same
   change.
2. Publish Fast-rea release artifacts under their own names, with checksums and the
   existing release workflows.
3. Re-run the [`bench/wasm`](bench/wasm/README.md) duel and the compiler benchmarks on
   the fork and record the results with the commands and the machine.

## Issues and license

Bug reports and ideas are welcome in [issues](https://github.com/sufiyan-sabeel/Fast-rea/issues).
Report security problems privately as described in [`.github/SECURITY.md`](.github/SECURITY.md).

Fast-rea is [MIT licensed](LICENSE). It is a fork of [anomalyco/blood](https://github.com/anomalyco/blood)
at tag `v0.0.30` (commit `c28f090`); copyright © 2026 Anomaly and contributors. See
[`NOTICE.md`](NOTICE.md) and [`THIRD-PARTY-NOTICES.md`](THIRD-PARTY-NOTICES.md) for attribution.
