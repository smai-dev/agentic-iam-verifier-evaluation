#!/usr/bin/env bash
set -uo pipefail
source "$(dirname -- "${BASH_SOURCE[0]}")/common.sh"
CONFIG=16_large_secure

# Allowed role assumptions and scoped delegation do not authorize secret access.
run_case "$CONFIG" target_protected SAFE raw all \
    --depth 4 --base-k-step 1 --k-step 1 \
    --cex-vars actor,request,event,agents,roles,sessions,delegations

# The only delegation scope remains bounded by the independent ceiling.
run_case "$CONFIG" no_unauthorized_delegation SAFE raw all \
    --depth 4 --base-k-step 1 --k-step 1 \
    --cex-vars actor,request,event,agents,delegations,sessions

# A nonzero script status means at least one check did not match expectations.
if (( failures != 0 )); then exit 1; fi
exit 0
