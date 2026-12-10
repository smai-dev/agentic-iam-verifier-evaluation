#!/usr/bin/env bash
set -uo pipefail
source "$(dirname -- "${BASH_SOURCE[0]}")/common.sh"
CONFIG=02_direct_policy_escalation

# A permitted attachment of a previously unattached policy can authorize the forbidden operation.
run_case "$CONFIG" target_protected UNSAFE raw all \
    --depth 2 --base-k-step 1 --k-step 1 \
    --cex-vars actor,request,event,users,policies,sessions

# A nonzero script status means at least one check did not match expectations.
if (( failures != 0 )); then exit 1; fi
exit 0
