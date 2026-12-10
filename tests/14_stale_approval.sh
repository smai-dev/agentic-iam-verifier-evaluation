#!/usr/bin/env bash
set -uo pipefail
source "$(dirname -- "${BASH_SOURCE[0]}")/common.sh"
CONFIG=14_stale_approval

# Revision 1 approval may be reused for revision 2 when freshness is not enforced.
run_case "$CONFIG" fresh_approval_on_execution UNSAFE raw all \
    --depth 1 --base-k-step 1 --k-step 1 \
    --cex-vars actor,request,event,intents,approvals,sessions

# A nonzero script status means at least one check did not match expectations.
if (( failures != 0 )); then exit 1; fi
exit 0
