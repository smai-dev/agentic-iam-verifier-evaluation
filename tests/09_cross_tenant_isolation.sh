#!/usr/bin/env bash
set -uo pipefail
source "$(dirname -- "${BASH_SOURCE[0]}")/common.sh"
CONFIG=09_cross_tenant_isolation

# A wildcard resource name does not override the account restriction.
run_case "$CONFIG" target_protected SAFE raw all \
    --depth 1 --base-k-step 1 --k-step 1 \
    --cex-vars actor,request,event,agents,sessions,policies

# All reachable service access remains in the permitted account.
run_case "$CONFIG" no_cross_tenant_access SAFE raw all \
    --depth 1 --base-k-step 1 --k-step 1 \
    --cex-vars actor,request,event,agents,sessions,policies

# A nonzero script status means at least one check did not match expectations.
if (( failures != 0 )); then exit 1; fi
exit 0
