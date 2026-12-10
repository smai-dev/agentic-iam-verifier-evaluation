#!/usr/bin/env bash
# Execute all configuration tests and generate a verification summary.

set -uo pipefail

cd -- "$(dirname -- "${BASH_SOURCE[0]}")" || exit 1

shopt -s nullglob
scripts=([0-9][0-9]_*.sh)

if (( ${#scripts[@]} != 17 )); then
    printf 'Expected 17 numbered scripts, found %s.\n' "${#scripts[@]}" >&2
    exit 1
fi

: > results.txt || exit 1
: > summary.txt || exit 1

failed=0

# Execute all configuration tests.
for script in "${scripts[@]}"; do
    {
        echo '============================================================'
        echo "RUNNING: $script"
        echo '============================================================'
        bash "$script"
    } 2>&1 | tee -a results.txt

    statuses=("${PIPESTATUS[@]}")

    if (( statuses[0] != 0 || statuses[1] != 0 )); then
        failed=1
    fi
done

# Extract verification outcomes and solving times.
awk '
BEGIN {
    printf "%-40s %-30s %-12s %10s\n",
        "CONFIGURATION", "PROPERTY", "RESULT", "TIME (s)"
}

{
    # Remove terminal colour sequences.
    gsub(/\033\[[0-9;]*m/, "")
    sub(/\r$/, "")
}

/^=== .* \| .* ===$/ {
    elapsed = 0
    measured = 0
}

/^\[ATTEMPT\] .*\(wall limit:/ {
    elapsed = 0
    measured = 0
}

/^\[SOLVE\] Solving time( \(raw property\))?: [0-9]+(\.[0-9]+)? seconds$/ {
    elapsed += $(NF-1)
    measured = 1
}

/^TEST_RESULT / && NF == 6 {
    key = $2 SUBSEP $3

    if (seen[key]++)
        duplicates++

    timing = (measured && $5 ~ /^(SAFE|UNSAFE|UNKNOWN)$/) \
        ? sprintf("%.4f", elapsed) : "-"

    printf "%-40s %-30s %-12s %10s\n",
        $2, $3, $5, timing

    outcomes[$5]++
    verdicts[$6]++
    total++
}

END {
    printf "\nSAFE: %d | UNSAFE: %d | UNKNOWN: %d | TIMEOUT: %d | ERROR: %d | NO_RESULT: %d | TOTAL: %d\n",
        outcomes["SAFE"],
        outcomes["UNSAFE"],
        outcomes["UNKNOWN"],
        outcomes["TIMEOUT"],
        outcomes["ERROR"],
        outcomes["NO_RESULT"],
        total

    printf "PASS: %d | FAIL: %d | UNRESOLVED: %d | ERROR: %d | DUPLICATES: %d\n",
        verdicts["PASS"],
        verdicts["FAIL"],
        verdicts["UNRESOLVED"],
        verdicts["ERROR"],
        duplicates

    if (total != 26 || duplicates || verdicts["PASS"] != 26)
        exit 1
}
' results.txt > summary.txt || failed=1

echo
cat summary.txt

printf '\nFull output: %s/results.txt\n' "$PWD"
printf 'Summary:     %s/summary.txt\n' "$PWD"

exit "$failed"