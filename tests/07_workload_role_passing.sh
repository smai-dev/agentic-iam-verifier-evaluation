#!/usr/bin/env bash
set -uo pipefail
source "$(dirname -- "${BASH_SOURCE[0]}")/common.sh"
CONFIG=07_workload_role_passing

# A role-bearing workload can exercise authority on behalf of its originating agent.
run_case "$CONFIG" target_protected UNSAFE raw all \
    --depth 3 --base-k-step 1 --k-step 1 \
    --cex-vars actor,request,event,workloads,roles,sessions,policies

# A nonzero script status means at least one check did not match expectations.
if (( failures != 0 )); then exit 1; fi
exit 0
