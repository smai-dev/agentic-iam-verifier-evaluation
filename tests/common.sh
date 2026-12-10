#!/usr/bin/env bash
# Shared test driver. One explicitly profiled verification per check.
TEST_DIR=$(cd -- "$(dirname -- "${BASH_SOURCE[0]}")" && pwd) || exit 1
ROOT_DIR=$(cd -- "$TEST_DIR/.." && pwd) || exit 1
cd -- "$ROOT_DIR" || exit 1

PYTHON=${PYTHON:-python}
TEST_TIMEOUT=${TEST_TIMEOUT:-900}
CONFIG_DIR=${CONFIG_DIR:-$ROOT_DIR/configurations}
IAM_BINARY=${IAM_BINARY:-$ROOT_DIR/iam_cli.dist/agentic-iam}
# Zero disables only the per-query limit; the wall clock limit remains.
STRUCTURAL_TIMEOUT_MS=${STRUCTURAL_TIMEOUT_MS:-5000}
SOLVER_TIMEOUT_MS=${SOLVER_TIMEOUT_MS:-60000}

if [[ -n "$IAM_BINARY" ]]; then
    [[ -x "$IAM_BINARY" ]] || { echo "Missing executable: $IAM_BINARY" >&2; exit 1; }
    VERIFIER=("$IAM_BINARY")
else
    command -v "$PYTHON" >/dev/null 2>&1 || { echo "Missing Python: $PYTHON" >&2; exit 1; }
    VERIFIER=("$PYTHON" -X faulthandler -u -m iam.verifier)
fi
command -v timeout >/dev/null 2>&1 || { echo 'GNU timeout is required.' >&2; exit 1; }
# One direct solver invocation per check. The explicit test profile comes
# from a previous successful run or a documented proof strategy, never
# from the expected result during execution.
failures=0
run_case() {
    local config=$1 property=$2 expected=$3 strategy=$4 optimization=$5
    shift 5
    local logfile status log_status actual verdict
    local -a lemma_flags=() opt_flags=(--incremental-bmc --split-induction)
    case "$strategy" in
        raw) lemma_flags=(--no-lemmas) ;;
        manual) ;;
        *) echo "Invalid lemma strategy: $strategy" >&2; failures=$((failures+1)); return 0 ;;
    esac
    case "$optimization" in
        all) opt_flags+=(--structural-induction --structural-timeout-ms "$STRUCTURAL_TIMEOUT_MS") ;;
        split) ;;
        *) echo "Invalid optimization strategy: $optimization" >&2; failures=$((failures+1)); return 0 ;;
    esac
    if [[ "$SOLVER_TIMEOUT_MS" != 0 ]]; then
        opt_flags+=(--timeout-ms "$SOLVER_TIMEOUT_MS")
    fi
    local -a cmd=("${VERIFIER[@]}" "$CONFIG_DIR/$config.json" --property "$property"
        "${lemma_flags[@]}" "${opt_flags[@]}" "$@")
    printf '\n=== %s | %s ===\n' "$config" "$property"
    printf 'Expected: %s\n' "$expected"
    printf 'COMMAND:'; printf ' %q' "${cmd[@]}"; printf '\n'

    logfile=$(mktemp) || { failures=$((failures+1)); return 0; }
    # A timeout or nonzero UNSAFE exit must not abort the remaining checks.
    timeout --kill-after=5s "$TEST_TIMEOUT" "${cmd[@]}" 2>&1 | tee "$logfile"
    local -a statuses=("${PIPESTATUS[@]}")
    status=${statuses[0]}; log_status=${statuses[1]}
    # Use the final result, not intermediate solver output during lemma rechecks.
    actual=$(sed -E 's/\x1B\[[0-9;]*m//g; s/\r$//' "$logfile" |
        awk '/^SOLVER_RESULT=(SAFE|UNSAFE|UNKNOWN|ERROR)$/ {sub(/^SOLVER_RESULT=/, ""); result=$0} END {print result}')
    rm -f -- "$logfile"
    if (( log_status != 0 )); then
        actual=ERROR
    elif (( status == 124 || status == 137 )); then
        actual=TIMEOUT
    else
        # Verify the CLI exit code and its terminal result agree.
        case "$actual:$status" in
            SAFE:0|UNSAFE:1|UNKNOWN:2|ERROR:3) ;;
            :0) actual=NO_RESULT ;;
            *) actual=ERROR ;;
        esac
    fi
    case "$actual" in
        SAFE|UNSAFE) if [[ "$actual" == "$expected" ]]; then verdict=PASS; else verdict=FAIL; fi ;;
        UNKNOWN|TIMEOUT) verdict=UNRESOLVED ;;
        *) verdict=ERROR ;;
    esac
    [[ "$verdict" == PASS ]] || failures=$((failures+1))
    printf 'Exit status: %s\n' "$status"
    printf 'TEST_RESULT %s %s %s %s %s\n' "$config" "$property" "$expected" "$actual" "$verdict"
    return 0
}
