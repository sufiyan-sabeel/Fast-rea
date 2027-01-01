#!/bin/sh
# Tests for the fast-rea command line (tools/fast-rea/fast-rea).
#
# Runs against a real blood compiler when one is available ($FAST_REA_BLOOD or
# `blood` on PATH), and against a stub compiler otherwise, so the branding
# logic is covered in CI even when no compiler has been built yet.
#
#   sh tools/fast-rea/test_fast_rea.sh
#
# Exit status 0 when every check passes.

set -u

here=$(cd "$(dirname "$0")" && pwd)
shim="$here/fast-rea"
fail=0
passed=0
total=0

check() {
    total=$((total + 1))
    if [ "$2" = "$3" ]; then
        passed=$((passed + 1))
    else
        fail=$((fail + 1))
        printf 'FAIL %s\n  expected: %s\n  actual:   %s\n' "$1" "$3" "$2"
    fi
}

contains() {
    total=$((total + 1))
    case "$2" in
    *"$3"*)
        passed=$((passed + 1))
        ;;
    *)
        fail=$((fail + 1))
        printf 'FAIL %s\n  expected output to contain: %s\n  output: %s\n' "$1" "$3" "$2"
        ;;
    esac
}

work=$(mktemp -d 2>/dev/null || mktemp -d -t fastrea)
trap 'rm -rf "$work"' EXIT INT TERM

real=""
if [ -n "${FAST_REA_BLOOD:-}" ] && [ -x "${FAST_REA_BLOOD}" ]; then
    real="$FAST_REA_BLOOD"
elif command -v blood >/dev/null 2>&1; then
    real=$(command -v blood)
fi

if [ -n "$real" ]; then
    mode="real compiler: $real"
    version_line=$("$real" --version 2>/dev/null | head -n 1)
    version=$(printf '%s\n' "$version_line" | awk '{print $2}')
else
    mode="stub compiler"
    version="0.0.30"
    cat >"$work/blood" <<'STUB'
#!/bin/sh
case "${1:-}" in
--version) printf 'blood 0.0.30 (#b47e811c, store vintage #0a10e4f8)\n' ;;
--help) printf 'usage: blood [options] <verb> [args]\n  check      typecheck & ownership\n' ;;
check) printf 'ok: check\n' ;;
*) printf 'stub: %s\n' "$*"; exit 7 ;;
esac
STUB
    chmod +x "$work/blood"
    real="$work/blood"
fi
printf 'fast-rea shim tests (%s)\n' "$mode"

# --version is Fast-rea branded and keeps the compiler's version and detail.
out=$(FAST_REA_BLOOD="$real" "$shim" --version 2>&1)
contains "--version names Fast-rea" "$out" "Fast-rea $version"
contains "--version names the Blood compiler" "$out" "Blood compiler $version"
contains "--version keeps the compiler detail" "$out" "#b47e811c"
total=$((total + 1))
case "$out" in
"blood "*) fail=$((fail + 1)); printf 'FAIL --version still starts with the blood name: %s\n' "$out" ;;
*) passed=$((passed + 1)) ;;
esac

# --help is Fast-rea branded in its usage line.
out=$(FAST_REA_BLOOD="$real" "$shim" --help 2>&1)
contains "--help prints the Fast-rea header" "$out" "Fast-rea: the Fast-rea compiler driver"
contains "--help usage line says fast-rea" "$out" "usage: fast-rea"
total=$((total + 1))
case "$out" in
*"usage: blood"*) fail=$((fail + 1)); printf 'FAIL --help still prints "usage: blood"\n' ;;
*) passed=$((passed + 1)) ;;
esac

# A bare invocation prints the same branded usage.
out=$(FAST_REA_BLOOD="$real" "$shim" 2>&1)
contains "bare invocation prints the Fast-rea header" "$out" "Fast-rea: the Fast-rea compiler driver"

# Every other verb reaches the compiler unchanged.
if [ "$mode" = "stub compiler" ]; then
    out=$(FAST_REA_BLOOD="$real" "$shim" check 2>&1)
    check "check reaches the compiler" "$out" "ok: check"
else
    # A real compiler needs a package to check: scaffold one, then check it.
    (cd "$work" && "$real" new demo >/dev/null 2>&1)
    out=$(cd "$work/demo" && FAST_REA_BLOOD="$real" "$shim" check 2>&1)
    contains "check reaches the compiler" "$out" "ok: check"
fi

# Unknown verbs keep the compiler's exit status.
if [ "$mode" = "stub compiler" ]; then
    FAST_REA_BLOOD="$real" "$shim" bogus >/dev/null 2>&1
    check "compiler exit status is passed through" "$?" "7"
fi

# A missing compiler is reported, not guessed.
out=$(PATH="$work/empty-path" FAST_REA_BLOOD="" "$shim" check 2>&1)
code=$?
check "missing compiler exits 2" "$code" "2"
contains "missing compiler explains what to do" "$out" "cannot find the blood compiler"

# A bad FAST_REA_BLOOD is reported.
out=$(FAST_REA_BLOOD="$work/nope" "$shim" check 2>&1)
code=$?
check "bad FAST_REA_BLOOD exits 2" "$code" "2"
contains "bad FAST_REA_BLOOD names the variable" "$out" "FAST_REA_BLOOD"

printf '%s checks, %s passed, %s failed\n' "$total" "$passed" "$fail"
[ "$fail" -eq 0 ]
