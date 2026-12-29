#!/usr/bin/env bash
#
# mayhem/test.sh — RUN this repo's OWN functional test suite (already built by mayhem/build.sh).
# exit 0 = pass. EDIT per repo. PATCH-grade oracle: after an agent patches the source, the grader
# rebuilds (build.sh) then runs this. DELETE this file if the repo has no meaningful tests.
#
# IMPORTANT:
#  * Must assert BEHAVIOR/OUTPUT, not just exit status. The oracle has to check asserted values /
#    golden-output diffs / known-answer results — so a PATCH that "fixes" a bug by making the program
#    exit(0) (or any no-op) FAILS here. Running inputs and checking only "exit 0 / didn't crash" is
#    NOT a functional test (it's trivially reward-hackable) — use the project's real assertion suite.
#  * Do NOT build here — mayhem/build.sh already compiled the test suite (with the project's normal
#    flags). This script only RUNS the pre-built tests and reports counts. If the test runner is
#    missing, that's a build.sh bug — fail loudly rather than silently rebuilding.
#  * REQUIRED OUTPUT — a CTRF (https://ctrf.io) summary so Mayhem/the PATCH grader reads the counts:
#      - writes a CTRF JSON report to ${CTRF_REPORT:-$SRC/ctrf-report.json}, and
#      - prints a one-line `CTRF {...}` marker to stdout (same JSON, compact).
#    Only `results.summary` (with tests/passed/failed/pending/skipped/other) is required.
#    Use the emit_ctrf helper below; it computes tests = passed+failed+skipped and sets the exit
#    code (0 iff failed==0). Map your framework's output to passed/failed/skipped.
set -uo pipefail
[ -n "${SOURCE_DATE_EPOCH:-}" ] || unset SOURCE_DATE_EPOCH
: "${MAYHEM_JOBS:=$(nproc)}"   # build parallelism; env-overridable, falls back to nproc (use -j"$MAYHEM_JOBS")
cd "$SRC"

# emit_ctrf <tool> <passed> <failed> [skipped] [pending] [other]
# Writes a CTRF report (file + stdout `CTRF {...}` marker) and returns non-zero iff failed>0.
emit_ctrf() {
  local tool="$1" passed="$2" failed="$3" skipped="${4:-0}" pending="${5:-0}" other="${6:-0}"
  local tests=$(( passed + failed + skipped + pending + other ))
  cat > "${CTRF_REPORT:-$SRC/ctrf-report.json}" <<JSON
{
  "results": {
    "tool": { "name": "$tool" },
    "summary": {
      "tests": $tests,
      "passed": $passed,
      "failed": $failed,
      "pending": $pending,
      "skipped": $skipped,
      "other": $other
    }
  }
}
JSON
  printf 'CTRF {"results":{"tool":{"name":"%s"},"summary":{"tests":%d,"passed":%d,"failed":%d,"pending":%d,"skipped":%d,"other":%d}}}\n' \
    "$tool" "$tests" "$passed" "$failed" "$pending" "$skipped" "$other"
  [ "$failed" -eq 0 ]
}

BINS="$SRC/target-test/test-bins.txt"
[ -s "$BINS" ] || { echo "ERROR: $BINS missing — mayhem/build.sh must build the tests" >&2; exit 1; }
passed=0; failed=0; skipped=0
while read -r bin; do
  [ -x "$bin" ] || { echo "ERROR: missing test binary $bin" >&2; exit 1; }
  out=$("$bin" 2>&1) || true
  echo "$out" | tail -3
  line=$(echo "$out" | grep -E '^test result:' | tail -1)
  p=$(echo "$line" | sed -nE 's/.* ([0-9]+) passed.*/\1/p'); f=$(echo "$line" | sed -nE 's/.* ([0-9]+) failed.*/\1/p')
  s=$(echo "$line" | sed -nE 's/.* ([0-9]+) ignored.*/\1/p')
  passed=$((passed + ${p:-0})); failed=$((failed + ${f:-0})); skipped=$((skipped + ${s:-0}))
done < "$BINS"
# Doctests (upstream's scripts/test.sh runs them too): rustdoc compiles each one when it runs, so this is the one
# place cargo is invoked here; normal flags (no RUSTFLAGS), the dependencies are already built in target-test/.
doc_out=$(unset RUSTFLAGS; CARGO_TARGET_DIR="$SRC/target-test" cargo test --doc --all-features 2>&1) || true
echo "$doc_out" | tail -5
doc_line=$(echo "$doc_out" | grep -E '^test result:' | tail -1)
[ -n "$doc_line" ] || { echo "ERROR: doctests produced no result line" >&2; failed=$((failed + 1)); }
p=$(echo "$doc_line" | sed -nE 's/.* ([0-9]+) passed.*/\1/p'); f=$(echo "$doc_line" | sed -nE 's/.* ([0-9]+) failed.*/\1/p')
s=$(echo "$doc_line" | sed -nE 's/.* ([0-9]+) ignored.*/\1/p')
passed=$((passed + ${p:-0})); failed=$((failed + ${f:-0})); skipped=$((skipped + ${s:-0}))
# Behavioral floor: the unit tests assert parsed names/values/round trips (src/parse.rs, src/lib.rs, jars).
# A neutered binary prints no `test result:` line, so passed stays 0 and this fails.
[ "$passed" -ge 50 ] || { echo "ERROR: only $passed tests passed (expected >= 50)" >&2; failed=$((failed + 1)); }
emit_ctrf "cargo-test" "$passed" "$failed" "$skipped"
