#!/bin/sh
# Compiles the project for both processors (on a mirrored copy), then runs the automated tests on a new data file.
# Override the runtime with FOURD=/path/to/4D.
cd "$(dirname "$0")/.."
python3 tools/build_catalog.py >/dev/null || exit 1
FOURD="${FOURD:-/Applications/4D 21.3 LTS (100719)/4D.app/Contents/MacOS/4D}"
MIRROR="${TMPDIR:-/tmp}/expedition-mirror"
mkdir -p validation-out "$MIRROR"; rm -rf validation-out/tests "$MIRROR/validation-out" validation-out/compile.json
rsync -a --delete Project Resources "$MIRROR/"
# The two runs are sequential: a concurrent compile and test run has crashed 4D in this environment.
timeout 150 "$FOURD" --headless --project="$MIRROR/Project/Expedition.4DProject" --dataless --skip-onstartup --startup-method=Build_Compile >validation-out/compile-log.txt 2>&1
timeout 150 "$FOURD" --headless --project="$PWD/Project/Expedition.4DProject" --opening-mode interpreted --data="$PWD/validation-out/tests/Data/test.4DD" --create-data --skip-onstartup --startup-method=Test_Run >validation-out/test-log.txt 2>&1
cp "$MIRROR/validation-out/compile.json" validation-out/ 2>/dev/null
grep -a "ERROR" validation-out/test-log.txt
grep -E "^(FAIL|TOTAL)" validation-out/tests/results.txt
grep -q '"success": *true' validation-out/compile.json || { echo "FAIL: compile, see validation-out/compile.json"; exit 1; }
grep -q '^TOTAL .* failed 0$' validation-out/tests/results.txt || exit 1
echo "OK: compiled for both processors, all tests passed"
# Reopen the same data file without creating anything, and compare it with the figures the run left behind.
timeout 150 "$FOURD" --headless --project="$PWD/Project/Expedition.4DProject" --opening-mode interpreted --data="$PWD/validation-out/tests/Data/test.4DD" --skip-onstartup --startup-method=Test_Run --user-param=reopen >validation-out/reopen-log.txt 2>&1
grep -a -E "^(PASS|FAIL) reopen" validation-out/tests/reopen.txt
grep -q '^PASS reopen' validation-out/tests/reopen.txt && ! grep -q '^FAIL' validation-out/tests/reopen.txt || { echo "FAIL: reopen, see validation-out/tests/reopen.txt"; exit 1; }
echo "OK: the data reopened unchanged"

